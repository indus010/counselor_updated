param(
    [switch]$Release,
    [string]$Device = "windows"
)

$ErrorActionPreference = "Stop"

# ==============================
# Project paths
# ==============================
$projectRoot = Split-Path -Parent $PSScriptRoot
$backendPath = Join-Path $projectRoot "backend"
$flutterPath = Join-Path $projectRoot "apps\app_user"
$pythonExe  = Join-Path $backendPath "venv\Scripts\python.exe"

# ==============================
# Validate backend venv
# ==============================
if (!(Test-Path $pythonExe)) {
    Write-Error "Python virtual environment NOT found:"
    Write-Host "  $pythonExe" -ForegroundColor Red
    Write-Host ""
    Write-Host "Create it using:" -ForegroundColor Yellow
    Write-Host "  cd backend" -ForegroundColor Cyan
    Write-Host "  py -m venv venv" -ForegroundColor Cyan
    Write-Host "  .\venv\Scripts\activate" -ForegroundColor Cyan
    Write-Host "  pip install -r requirements.txt" -ForegroundColor Cyan
    exit 1
}

Write-Host "Using Python:" -ForegroundColor Green
Write-Host "  $pythonExe" -ForegroundColor Green

# ==============================
# Validate folders
# ==============================
if (!(Test-Path $backendPath)) { throw "Backend folder not found" }
if (!(Test-Path $flutterPath)) { throw "Flutter app folder not found" }

# ==============================
# Logs
# ==============================
$logsDir = Join-Path $projectRoot "logs"
if (!(Test-Path $logsDir)) {
    New-Item -ItemType Directory -Path $logsDir | Out-Null
}

# ==============================
# Django commands
# ==============================
Push-Location $backendPath

Write-Host "Running makemigrations..." -ForegroundColor Cyan
& $pythonExe manage.py makemigrations

Write-Host "Running migrate..." -ForegroundColor Cyan
& $pythonExe manage.py migrate --noinput

Write-Host "Running django check..." -ForegroundColor Cyan
& $pythonExe manage.py check

Pop-Location

# ==============================
# Free port 8000
# ==============================
$backendPort = 8000
$portInfo = netstat -ano | findstr ":$backendPort"

if ($portInfo) {
    # Use a non-reserved variable name to avoid overwriting the automatic $PID
    $childPid = ($portInfo -split '\s+')[-1]
    Write-Host "Port $backendPort in use. Killing PID $childPid" -ForegroundColor Yellow
    taskkill /PID $childPid /F | Out-Null
    Start-Sleep -Seconds 2
}

# ==============================
# Start Daphne (ASGI)
# ==============================
Push-Location $backendPath

Write-Host "Starting Django (Daphne) on port $backendPort..." -ForegroundColor Green

$backendProcess = Start-Process `
    -FilePath $pythonExe `
    -ArgumentList "-m daphne core.asgi:application --bind 0.0.0.0 --port $backendPort" `
    -NoNewWindow `
    -PassThru `
    -RedirectStandardOutput (Join-Path $logsDir "backend_out.log") `
    -RedirectStandardError (Join-Path $logsDir "backend_err.log")

Pop-Location

Start-Sleep -Seconds 3

if ($backendProcess.HasExited) {
    Write-Error "Backend failed to start. Check logs in /logs folder."
    exit 1
}

Write-Host "Backend running at http://127.0.0.1:$backendPort" -ForegroundColor Green

# ==============================
# Flutter detection
# ==============================
$flutterCmd = Get-Command flutter -ErrorAction SilentlyContinue
if (!$flutterCmd) {
    Write-Warning "Flutter not found in PATH."
    Write-Host "Backend will continue running." -ForegroundColor Yellow
    Wait-Process -Id $backendProcess.Id
    exit 0
}

# ==============================
# Start Flutter
# ==============================
Push-Location $flutterPath

$flutterArgs = @("run", "-d", $Device)
if ($Release) {
    $flutterArgs += "--release"
}

# Android emulator backend IP
if ($Device -match "^emulator-") {
    $flutterArgs += "--dart-define=BACKEND_BASE_URL=http://10.0.2.2:$backendPort/api"
}

Write-Host "Starting Flutter on device: $Device" -ForegroundColor Cyan
flutter @flutterArgs

Pop-Location

# ==============================
# Cleanup
# ==============================
Write-Host "Stopping backend..." -ForegroundColor Yellow
if ($backendProcess -and !$backendProcess.HasExited) {
    $backendProcess.Kill()
}

Write-Host "All processes stopped." -ForegroundColor Green
