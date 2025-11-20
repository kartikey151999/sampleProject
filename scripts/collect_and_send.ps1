Param(
    [string]$GatewayUrl = 'http://127.0.0.1:8000/ingest'
)

function Get-TotalDiskUsagePercent {
    $disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3"
    $totalSize = 0
    $totalFree = 0
    foreach ($d in $disks) {
        $totalSize += [int64]$d.Size
        $totalFree += [int64]$d.FreeSpace
    }
    if ($totalSize -eq 0) { return 0 }
    $used = $totalSize - $totalFree
    return [math]::Round(($used / $totalSize) * 100, 2)
}

try {
    $cpu = Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average | Select -ExpandProperty Average
    $os = Get-CimInstance Win32_OperatingSystem
    $ramPercent = if ($os.TotalVisibleMemorySize -gt 0) { [math]::Round((($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / $os.TotalVisibleMemorySize) * 100, 2) } else { 0 }
    $diskPercent = Get-TotalDiskUsagePercent
    try {
        $lastBoot = [Management.ManagementDateTimeConverter]::ToDateTime($os.LastBootUpTime)
    }
    catch {
        # On some systems the LastBootUpTime may already be returned as a localized datetime string
        try { $lastBoot = [datetime]$os.LastBootUpTime } catch { $lastBoot = (Get-Date) }
    }
    $uptime = (Get-Date) - $lastBoot
    $processCount = (Get-Process).Count

    $payload = [PSCustomObject]@{
        timestamp = (Get-Date).ToString("o")
        cpu_percent = [math]::Round($cpu,2)
        ram_percent = $ramPercent
        disk_percent = $diskPercent
        uptime_seconds = [int]$uptime.TotalSeconds
        process_count = $processCount
        hostname = $env:COMPUTERNAME
    }

    $json = $payload | ConvertTo-Json -Depth 5

    Write-Output "Posting metrics to $GatewayUrl : $json"

    Invoke-RestMethod -Uri $GatewayUrl -Method Post -Body $json -ContentType 'application/json' -ErrorAction Stop
    Write-Output "Posted successfully."
}
catch {
    Write-Error "Error collecting or sending metrics: $_"
}
