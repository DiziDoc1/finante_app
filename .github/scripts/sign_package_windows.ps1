# Signs the Windows build, packages it with Inno Setup, verifies every
# signature and smoke-tests the installer (silent install, desktop shortcut,
# app starts and its sync server answers). Run from the repository root on CI.
param([Parameter(Mandatory)] [string] $Version)
$ErrorActionPreference = 'Stop'

$envFile = Get-Content signing/signing.env | Where-Object { $_ -match '=' }
$cfg = @{}; foreach ($l in $envFile) { $k, $v = $l -split '=', 2; $cfg[$k] = $v.Trim() }
$pfx = (Resolve-Path signing/windows-codesign.pfx).Path
$pfxPass = $cfg['WINDOWS_PFX_PASSWORD']

$signtool = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\signtool.exe" |
  Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
if (-not $signtool) { throw 'signtool.exe not found' }

function Sign-File([string] $path) {
  $servers = 'http://timestamp.digicert.com', 'http://timestamp.sectigo.com', 'http://time.certum.pl'
  foreach ($ts in $servers) {
    & $signtool sign /fd sha256 /f $pfx /p $pfxPass /tr $ts /td sha256 /d 'Finante' $path
    if ($LASTEXITCODE -eq 0) { return }
    Start-Sleep -Seconds 3
  }
  throw "Signing failed: $path"
}

# 1. Sign the app binaries.
$release = 'build\windows\x64\runner\Release'
Get-ChildItem $release -Recurse -Include *.exe, *.dll | ForEach-Object { Sign-File $_.FullName }

# 2. Build the installer.
$iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
if (-not (Test-Path $iscc)) {
  choco install innosetup -y --no-progress | Out-Null
}
& $iscc "/DAppVersion=$Version" windows\installer\finante.iss
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup failed' }
$setup = (Resolve-Path build\installer\Finante-Setup.exe).Path
Sign-File $setup

# 3. Verify signatures. A self-signed certificate is trusted only on this
#    runner (never on users' machines) so that chain validation can be checked.
if (-not $cfg['WINDOWS_TRUSTED_CERT']) {
  $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($pfx, $pfxPass)
  foreach ($store in 'Root', 'TrustedPublisher') {
    $s = New-Object System.Security.Cryptography.X509Certificates.X509Store($store, 'LocalMachine')
    $s.Open('ReadWrite'); $s.Add($cert); $s.Close()
  }
}
foreach ($f in @($setup, (Join-Path $release 'finante_app.exe'))) {
  & $signtool verify /pa /all $f
  if ($LASTEXITCODE -ne 0) { throw "Signature verification failed: $f" }
  $sig = Get-AuthenticodeSignature $f
  if ($sig.Status -ne 'Valid') { throw "Authenticode status $($sig.Status): $f" }
  if (-not $sig.TimeStamperCertificate) { throw "Missing timestamp: $f" }
  Write-Host "OK signature: $f  ($($sig.SignerCertificate.Subject))"
}

# 4. Smoke test: silent install, shortcut, app launches and serves /health.
$p = Start-Process $setup -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -PassThru -Wait
if ($p.ExitCode -ne 0) { throw "Installer exit code $($p.ExitCode)" }
$exe = Join-Path $env:LOCALAPPDATA 'Programs\Finante\finante_app.exe'
if (-not (Test-Path $exe)) { throw "App not installed at $exe" }
$lnk = Get-ChildItem ([Environment]::GetFolderPath('Desktop')) -Filter 'Finan*.lnk' | Select-Object -First 1
if (-not $lnk) { throw 'Desktop shortcut missing' }
# The shortcut is named "Finanțe.lnk"; WScript.Shell maps the path to the ANSI
# code page (no "ț" on the runner) and reads an empty shortcut, so use the
# Unicode Shell.Application API instead.
$shell = New-Object -ComObject Shell.Application
$target = $shell.NameSpace($lnk.DirectoryName).ParseName($lnk.Name).GetLink.Path
if (-not $target -or [IO.Path]::GetFullPath($target) -ne [IO.Path]::GetFullPath($exe)) {
  throw "Shortcut '$($lnk.Name)' points to '$target', expected '$exe'"
}
Write-Host "OK installed: $exe ; shortcut: $($lnk.Name)"

# The installer's firewall task: allow on private networks (local subnet only),
# block on public/domain networks, both bound to the installed exe.
$fw = @(Get-NetFirewallRule -DisplayName 'Finante - sincronizare telefon' -ErrorAction SilentlyContinue)
$allow = $fw | Where-Object { $_.Action -eq 'Allow' -and $_.Profile -eq 'Private' }
$block = $fw | Where-Object { $_.Action -eq 'Block' }
if (-not $allow -or -not $block) { throw "Firewall rules missing: found $($fw.Count)" }
foreach ($r in $fw) {
  $prog = ($r | Get-NetFirewallApplicationFilter).Program
  if ([IO.Path]::GetFullPath($prog) -ne [IO.Path]::GetFullPath($exe)) { throw "Firewall rule for '$prog', expected '$exe'" }
}
if (($allow | Get-NetFirewallAddressFilter).RemoteAddress -ne 'LocalSubnet') { throw 'Allow rule is not limited to the local subnet' }
Write-Host "OK firewall: allow private/LocalSubnet, block $($block.Profile)"

$app = Start-Process $exe -PassThru
$healthy = $false
for ($i = 0; $i -lt 30 -and -not $healthy; $i++) {
  Start-Sleep -Seconds 2
  if ($app.HasExited) { throw "App exited early with code $($app.ExitCode)" }
  try {
    # Self-signed certificate of the app; the phone pins it by fingerprint.
    $r = Invoke-RestMethod -Uri 'https://127.0.0.1:8787/health' -TimeoutSec 3 -SkipCertificateCheck
    if ($r.app -eq 'finante' -and $r.protocol -ge 2 -and $r.proof) { $healthy = $true }
  } catch { }
}
try {
  if (-not $healthy) { throw 'App started but its sync server never answered https /health' }
  $plain = $false
  try { Invoke-WebRequest -Uri 'http://127.0.0.1:8787/health' -TimeoutSec 3 | Out-Null; $plain = $true } catch { }
  if ($plain) { throw 'Sync server still answers plain HTTP' }
} finally {
  Stop-Process -Id $app.Id -Force -ErrorAction SilentlyContinue
}
Write-Host 'OK app started and answered https /health (plain HTTP refused)'
