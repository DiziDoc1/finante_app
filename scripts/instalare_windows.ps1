# Instalează / actualizează aplicația Finanțe pe Windows și creează iconița pe Desktop.
# Rulare: click dreapta pe "Instaleaza.bat" -> Deschide, sau din PowerShell:
#   powershell -ExecutionPolicy Bypass -File scripts\instalare_windows.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Need($cmd, $hint) {
  if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
    Write-Host "Lipseste '$cmd'. $hint" -ForegroundColor Red
    Read-Host "Apasa Enter pentru a inchide"; exit 1
  }
}
Need flutter 'Instaleaza Flutter si adauga-l in PATH (https://docs.flutter.dev/get-started/install/windows).'

if ((Get-Command git -ErrorAction SilentlyContinue) -and (Test-Path (Join-Path $root '.git'))) {
  Write-Host '==> Iau ultima versiune de pe GitHub...' -ForegroundColor Cyan
  git pull --ff-only
}

Write-Host '==> Instalez pachetele...' -ForegroundColor Cyan
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get a esuat' }

Write-Host '==> Generez codul bazei de date...' -ForegroundColor Cyan
dart run build_runner build --delete-conflicting-outputs
if ($LASTEXITCODE -ne 0) { throw 'build_runner a esuat' }

Write-Host '==> Construiesc aplicatia (cateva minute prima data)...' -ForegroundColor Cyan
flutter build windows --release
if ($LASTEXITCODE -ne 0) { throw 'flutter build windows a esuat (ai Visual Studio cu "Desktop development with C++"?)' }

$exe = Join-Path $root 'build\windows\x64\runner\Release\finante_app.exe'
$desktop = [Environment]::GetFolderPath('Desktop')
$lnk = Join-Path $desktop 'Finante.lnk'
$sh = New-Object -ComObject WScript.Shell
$s = $sh.CreateShortcut($lnk)
$s.TargetPath = $exe
$s.WorkingDirectory = Split-Path $exe
$s.IconLocation = "$exe,0"
$s.Save()

# Iconiță și pentru actualizare
$u = $sh.CreateShortcut((Join-Path $desktop 'Finante - Actualizare.lnk'))
$u.TargetPath = Join-Path $root 'Instaleaza.bat'
$u.WorkingDirectory = $root
$u.Save()

# APK pentru telefon (opțional, dacă există Android SDK)
if ($env:ANDROID_HOME -or $env:ANDROID_SDK_ROOT -or (Test-Path "$env:LOCALAPPDATA\Android\Sdk")) {
  Write-Host '==> Construiesc si APK-ul pentru telefon...' -ForegroundColor Cyan
  flutter build apk --release
  if ($LASTEXITCODE -eq 0) {
    Copy-Item 'build\app\outputs\flutter-apk\app-release.apk' (Join-Path $desktop 'Finante.apk') -Force
    Write-Host "APK copiat pe Desktop: Finante.apk (trimite-l pe telefon si instaleaza-l)." -ForegroundColor Green
  }
}

Write-Host "`nGata! Pe Desktop ai iconita 'Finante'." -ForegroundColor Green
Start-Process $exe
