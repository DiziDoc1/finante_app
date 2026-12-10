# Installs the signed test MSIX on the CI runner, starts the app from its
# package and checks that the sync server answers over HTTPS, then removes
# the package. The signing certificate must already be trusted on the runner
# (sign_package_windows.ps1 does that for the self-signed CI certificate).
param([Parameter(Mandatory)] [string] $IdentityName)
$ErrorActionPreference = 'Stop'

$msix = (Resolve-Path 'build\msix\Finante.msix').Path
Add-AppxPackage -Path $msix
$pkg = Get-AppxPackage -Name $IdentityName
if (-not $pkg) { throw "MSIX $IdentityName not installed" }
Write-Host "OK MSIX installed: $($pkg.PackageFullName)"

# Make sure the installer-based copy from the previous step is not running.
Get-Process finante_app -ErrorAction SilentlyContinue | Stop-Process -Force

Start-Process "shell:AppsFolder\$($pkg.PackageFamilyName)!finanteapp"
$healthy = $false
for ($i = 0; $i -lt 30 -and -not $healthy; $i++) {
  Start-Sleep -Seconds 2
  try {
    $r = Invoke-RestMethod -Uri 'https://127.0.0.1:8787/health' -TimeoutSec 3 -SkipCertificateCheck
    if ($r.app -eq 'finante' -and $r.protocol -ge 2) { $healthy = $true }
  } catch { }
}
# Read the paths before stopping the processes (Path is empty afterwards).
$paths = @(Get-Process finante_app -ErrorAction SilentlyContinue | ForEach-Object { $_.Path })
$fromPackage = @($paths | Where-Object { $_ -like "*\WindowsApps\*" })
Get-Process finante_app -ErrorAction SilentlyContinue | Stop-Process -Force
Remove-AppxPackage -Package $pkg.PackageFullName
if (-not $healthy) { throw 'Packaged app never answered https /health' }
if ($fromPackage.Count -eq 0) { throw "finante_app is not running from the package: $($paths -join ', ')" }
Write-Host "OK packaged app started from $($fromPackage[0]) and answered https /health"
