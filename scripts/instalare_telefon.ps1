# Instaleaza Finante.apk pe telefon de pe PC, prin cablu USB, cu adb.
#
# De ce: Google Play Protect ("protectie imbunatatita impotriva fraudei") blocheaza
# instalarea din browser, mesagerie sau manager de fisiere a aplicatiilor care
# citesc notificarile - exact ce face Finante cu notificarile bancii. Instalarea
# de pe PC prin adb nu trece prin acea verificare.
#
# Pe telefon, o singura data:
#   1. Setari -> Despre telefon -> apasa de 7 ori pe "Numar versiune" (Optiuni dezvoltator).
#   2. Setari -> Sistem -> Optiuni dezvoltator -> porneste "Depanare USB".
#   3. Conecteaza telefonul la PC prin cablu si accepta "Permiti depanarea USB?".
#
# Rulare:  powershell -ExecutionPolicy Bypass -File scripts\instalare_telefon.ps1 [-Apk cale\Finante.apk]
# Fara -Apk: cauta Finante.apk in Descarcari (Downloads), apoi in build\app\outputs\flutter-apk.
param([string] $Apk)
$ErrorActionPreference = 'Stop'

function Find-Adb {
  $candidates = @()
  foreach ($sdk in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, (Join-Path $env:LOCALAPPDATA 'Android\Sdk'))) {
    if ($sdk) { $candidates += (Join-Path $sdk 'platform-tools\adb.exe') }
  }
  $candidates += (Join-Path $env:LOCALAPPDATA 'Finante\platform-tools\adb.exe')
  foreach ($c in $candidates) { if (Test-Path $c) { return $c } }
  $inPath = Get-Command adb -ErrorAction SilentlyContinue
  if ($inPath) { return $inPath.Source }

  # Nu exista: descarcam Android platform-tools de la Google (cativa MB).
  Write-Host '==> Descarc Android platform-tools (adb) de la Google...' -ForegroundColor Cyan
  $dest = Join-Path $env:LOCALAPPDATA 'Finante'
  New-Item -ItemType Directory -Force $dest | Out-Null
  $zip = Join-Path $env:TEMP 'platform-tools-windows.zip'
  Invoke-WebRequest 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' -OutFile $zip
  Expand-Archive $zip -DestinationPath $dest -Force
  Remove-Item $zip
  return (Join-Path $dest 'platform-tools\adb.exe')
}

if (-not $Apk) {
  $downloads = (New-Object -ComObject Shell.Application).Namespace('shell:Downloads').Self.Path
  $root = Split-Path -Parent $PSScriptRoot
  foreach ($c in @((Join-Path $downloads 'Finante.apk'),
                   (Join-Path $root 'build\app\outputs\flutter-apk\app-release.apk'))) {
    if (Test-Path $c) { $Apk = $c; break }
  }
}
if (-not $Apk -or -not (Test-Path $Apk)) {
  throw 'Nu gasesc Finante.apk. Descarca-l de pe GitHub (Releases) in Descarcari sau da calea cu -Apk.'
}

$adb = Find-Adb
Write-Host "adb: $adb"
& $adb start-server | Out-Null
$devices = @(& $adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\S' })
if ($devices.Count -eq 0) {
  throw 'Niciun telefon conectat. Conecteaza-l prin USB cu "Depanare USB" pornita.'
}
if ($devices | Where-Object { $_ -match 'unauthorized' }) {
  throw 'Pe telefon apasa "Permite" la intrebarea despre depanarea USB, apoi ruleaza din nou.'
}
if ($devices.Count -gt 1) { throw "Sunt conectate mai multe dispozitive: $($devices -join '; ')" }

Write-Host "==> Instalez $Apk ..." -ForegroundColor Cyan
& $adb install -r $Apk
if ($LASTEXITCODE -ne 0) {
  throw 'Instalarea a esuat. Daca scrie INSTALL_FAILED_UPDATE_INCOMPATIBLE, pe telefon e o versiune semnata cu alta cheie: dezinstaleaz-o intai (datele de pe telefon se sincronizeaza din nou de pe PC).'
}
Write-Host "`nGata! Deschide Finante pe telefon." -ForegroundColor Green
