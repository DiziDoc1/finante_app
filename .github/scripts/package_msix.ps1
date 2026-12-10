# Packages the Windows build (build\windows\x64\runner\Release) as MSIX,
# with a firewall rule for the sync port declared in the package manifest
# (Windows applies it at install, so there is no "allow access" prompt, and
# only on private networks).
#
#   -Store   unsigned package for upload to Microsoft Partner Center. The Store
#            signs it with a Microsoft certificate, which Smart App Control
#            and SmartScreen trust. Identity values come from Partner Center
#            (Product identity page).
#   -Pfx     otherwise: sign with this certificate (CI test installs). The
#            -Publisher value must equal the certificate's subject.
#
# Run from the repository root after `flutter build windows --release`.
param(
  [Parameter(Mandatory)] [string] $Version,   # a.b.c.0 (the Store requires revision 0)
  [Parameter(Mandatory)] [string] $IdentityName,
  [Parameter(Mandatory)] [string] $Publisher,
  [Parameter(Mandatory)] [string] $PublisherDisplayName,
  [switch] $Store,
  [string] $Pfx,
  [string] $PfxPassword
)
$ErrorActionPreference = 'Stop'
if (-not $Store -and -not $Pfx) { throw 'Pass -Store or -Pfx' }

$common = @(
  '--identity-name', $IdentityName,
  '--publisher', $Publisher,
  '--publisher-display-name', $PublisherDisplayName,
  '--display-name', "Finan$([char]0x021B)e",  # "Finanțe", kept ASCII for Windows PowerShell 5.1
  '--version', $Version,
  '--logo-path', 'assets/icon/app_icon.png',
  '--capabilities', 'internetClient,privateNetworkClientServer',
  '--languages', 'ro-ro,ru-ru,en-us',
  '--architecture', 'x64',
  '--build-windows', 'false',
  '--output-path', 'build/msix',
  '--output-name', 'Finante'
)
if ($Store) {
  $common += '--store'
} else {
  $common += @('--certificate-path', (Resolve-Path $Pfx).Path, '--certificate-password', $PfxPassword)
}

dart run msix:build @common
if ($LASTEXITCODE -ne 0) { throw 'msix:build failed' }

# Firewall rule: inbound TCP 8787 for the app, private networks only.
$manifest = (Resolve-Path 'build\windows\x64\runner\Release\AppxManifest.xml').Path
$x = New-Object System.Xml.XmlDocument
$x.PreserveWhitespace = $false
$x.Load($manifest)
$foundation = 'http://schemas.microsoft.com/appx/manifest/foundation/windows10'
$desktop2 = 'http://schemas.microsoft.com/appx/manifest/desktop/windows10/2'
# windows.firewallRules is a package-level extension: Package/Extensions,
# after Applications.
$package = $x.DocumentElement
$extensions = $package.SelectSingleNode("*[local-name()='Extensions']")
if (-not $extensions) { $extensions = $package.AppendChild($x.CreateElement('Extensions', $foundation)) }
$ext = $x.CreateElement('desktop2', 'Extension', $desktop2)
$ext.SetAttribute('Category', 'windows.firewallRules')
$rules = $x.CreateElement('desktop2', 'FirewallRules', $desktop2)
$rules.SetAttribute('Executable', 'finante_app.exe')
$rule = $x.CreateElement('desktop2', 'Rule', $desktop2)
foreach ($kv in @{ Direction = 'in'; IPProtocol = 'TCP'; Profile = 'private'; LocalPortMin = '8787'; LocalPortMax = '8787' }.GetEnumerator()) {
  $rule.SetAttribute($kv.Key, $kv.Value)
}
[void] $rules.AppendChild($rule)
[void] $ext.AppendChild($rules)
[void] $extensions.AppendChild($ext)
$x.Save($manifest)
Write-Host 'OK firewall rule added to AppxManifest.xml'

dart run msix:pack @common
if ($LASTEXITCODE -ne 0) { throw 'msix:pack failed' }
$out = (Resolve-Path 'build\msix\Finante.msix').Path
Write-Host "OK MSIX: $out ($([math]::Round((Get-Item $out).Length / 1MB, 1)) MB)"
