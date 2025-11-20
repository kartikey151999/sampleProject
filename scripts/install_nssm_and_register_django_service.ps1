<#
Install NSSM (if missing) and register the Django ASGI application as a Windows service using uvicorn.

Run this script as Administrator.

Parameters:
 -ServiceName: name of the Windows service to create (default: SysHealthDjango)
 -VenvPath: path to the Python virtualenv (default: project .venv)
 -AppDir: path to `djangobackend` folder
 -Host/Port: host and port for uvicorn to serve Django ASGI
 -DjangoSecretKey/ForwardUrl: environment variables to set for the service

This script installs a service that runs `python -m uvicorn monitoring_backend.asgi:application`.
Use `nssm remove <ServiceName> confirm` to remove the service.
#>

param(
    [string]$ServiceName = 'SysHealthDjango',
    [string]$VenvPath = "C:\Users\Lenovo\OneDrive\Documents\KartikeyProject\.venv",
    [string]$AppDir = "C:\Users\Lenovo\OneDrive\Documents\KartikeyProject\djangobackend",
    [string]$Host = '127.0.0.1',
    [int]$Port = 8001,
    [string]$DjangoSecretKey = 'change-this-secret',
    [string]$AllowedHosts = '*'
)

function Ensure-Admin {
    $isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Error "This script must be run as Administrator. Right-click PowerShell and 'Run as Administrator'."
        exit 1
    }
}

function Get-NssmPath {
    $candidates = @(
        "$PSScriptRoot\nssm.exe",
        "$PSScriptRoot\nssm\win64\nssm.exe",
        "$env:ProgramFiles\nssm\nssm.exe",
        "$env:ProgramFiles(x86)\nssm\nssm.exe"
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { return (Resolve-Path $c).Path }
    }
    $which = Get-Command nssm -ErrorAction SilentlyContinue
    if ($which) { return $which.Source }
    return $null
}

function Download-Nssm {
    param([string]$OutDir)
    $url = 'https://nssm.cc/release/nssm-2.24.zip'
    $zip = Join-Path $OutDir 'nssm.zip'
    Write-Output "Downloading NSSM from $url to $zip ..."
    Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing -ErrorAction Stop
    Write-Output "Extracting NSSM..."
    Expand-Archive -Path $zip -DestinationPath $OutDir -Force
    Remove-Item $zip -Force
    $extracted = Get-ChildItem -Path $OutDir -Directory | Select-Object -First 1
    if ($null -eq $extracted) { throw 'NSSM archive extraction failed' }
    $nssmExe = Join-Path $extracted.FullName 'win64\nssm.exe'
    if (-not (Test-Path $nssmExe)) { $nssmExe = Join-Path $extracted.FullName 'win32\nssm.exe' }
    if (-not (Test-Path $nssmExe)) { throw 'NSSM executable not found after extraction' }
    return $nssmExe
}

Ensure-Admin

$nssm = Get-NssmPath
if (-not $nssm) {
    $tmp = Join-Path $env:TEMP ('nssm_install_' + [System.Guid]::NewGuid().ToString())
    New-Item -Path $tmp -ItemType Directory | Out-Null
    $nssm = Download-Nssm -OutDir $tmp
    Write-Output "Using NSSM at: $nssm"
}
else {
    Write-Output "Found existing nssm at: $nssm"
}

# Paths
$python = Join-Path $VenvPath 'Scripts\python.exe'
if (-not (Test-Path $python)) {
    Write-Error "Python executable not found at $python. Make sure your venv path is correct."
    exit 1
}

# Run Django ASGI via uvicorn
$uvicornArgs = "-m uvicorn monitoring_backend.asgi:application --host $Host --port $Port"

Write-Output "Registering service '$ServiceName' to run: $python $uvicornArgs"

# Install service
& $nssm install $ServiceName $python $uvicornArgs

# Set working directory
& $nssm set $ServiceName AppDirectory $AppDir

# Set environment variables for the service
$envPairs = @(
    "DJANGO_SECRET_KEY=$DjangoSecretKey",
    "DJANGO_ALLOWED_HOSTS=$AllowedHosts",
    "PYTHONUNBUFFERED=1"
)
& $nssm set $ServiceName AppEnvironmentExtra ($envPairs -join "`n")

# Configure service stdout/stderr redirection to files in AppDir\logs
$logDir = Join-Path $AppDir 'logs'
if (-not (Test-Path $logDir)) { New-Item -Path $logDir -ItemType Directory | Out-Null }
& $nssm set $ServiceName AppStdout (Join-Path $logDir 'stdout.log')
& $nssm set $ServiceName AppStderr (Join-Path $logDir 'stderr.log')

Write-Output "Starting service $ServiceName..."
& $nssm start $ServiceName

Write-Output "Service '$ServiceName' installed and started. Logs: $logDir\stdout.log and stderr.log"
