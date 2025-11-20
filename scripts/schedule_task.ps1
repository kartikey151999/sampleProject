Param(
    [string]$ScriptPath = "C:\Users\Lenovo\OneDrive\Documents\KartikeyProject\scripts\collect_and_send.ps1",
    [string]$TaskName = "SysHealthCollector"
)

if (-not (Test-Path $ScriptPath)) {
    Write-Error "Script not found at $ScriptPath"
    exit 1
}

$action = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`""

Write-Output "Registering scheduled task '$TaskName' to run every 5 minutes..."

schtasks /Create /SC MINUTE /MO 5 /TN $TaskName /TR $action /F | Out-Null

if ($LASTEXITCODE -eq 0) {
    Write-Output "Task '$TaskName' registered."
} else {
    Write-Error "Failed to register task. schtasks exit code: $LASTEXITCODE"
}
