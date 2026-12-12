<#
.SYNOPSIS
    Wi-Fi Walk Test Logger (Supports Traditional Chinese & English Windows)
.DESCRIPTION
    Logs BSSID, Band, Channel, Signal %, Receive/Transmit rates (Mbps),
    and Gateway Ping latency every 2 seconds to both screen and project root file.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\wifi_walk_test.ps1
#>

param(
    [string]$Gateway = "192.168.1.1",
    [int]$IntervalSeconds = 2,
    [string]$OutputPath = ""
)

if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $projectRoot = Split-Path -Parent $PSScriptRoot
    $OutputPath = Join-Path $projectRoot "wifi_walk_test.txt"
}

$header = "Time | BSSID | Band | Ch | Signal | Rx/Tx(Mbps) | PingGW"
Write-Host "Start Wi-Fi Walk Test (Press Ctrl+C to stop). Log: $OutputPath" -ForegroundColor Cyan
$header | Tee-Object -FilePath $OutputPath

while ($true) {
    $t = Get-Date -Format "HH:mm:ss"
    $w = (netsh wlan show interfaces) -join "`n"

    $bssid = if ($w -match '(?:AP BSSID|BSSID)\s*:\s*([0-9a-fA-F:]{17})') { $matches[1] } else { 'NONE' }
    $band  = if ($w -match '(?:Band|\u983b\u5e36)\s*:\s*([^\r\n]+)') { $matches[1].Trim() }
             elseif ($w -match '((?:2\.4|5|6)\s*GHz)') { $matches[1] }
             else { '-' }
    $ch    = if ($w -match '(?:Channel|\u983b\u9053)\s*:\s*(\d+)') { $matches[1] } else { '-' }
    $sig   = if ($w -match '(?:Signal|\u8a0a\u865f)\s*:\s*(\d+%)') { $matches[1] }
             elseif ($w -match ':\s*(\d+%)') { $matches[1] }
             else { '-' }
    $rx    = if ($w -match '(?:Receive rate|\u63a5\u6536\u901f\u7387)[^:]*:\s*([0-9.]+)') { $matches[1] } else { '-' }
    $tx    = if ($w -match '(?:Transmit rate|\u50b3\u8f38\u901f\u7387)[^:]*:\s*([0-9.]+)') { $matches[1] } else { '-' }

    $p = Test-Connection -ComputerName $Gateway -Count 1 -ErrorAction SilentlyContinue
    $ms = if ($p) { "$($p.ResponseTime)ms" } else { "DROP" }

    "$t | $bssid | $band | Ch $ch | $sig | $rx/$tx | $ms" | Tee-Object -FilePath $OutputPath -Append
    Start-Sleep -Seconds $IntervalSeconds
}