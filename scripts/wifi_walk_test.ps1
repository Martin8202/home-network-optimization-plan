<#
.SYNOPSIS
    Wi-Fi Walk Test Logger (Language-Independent for any Windows UI language)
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
    $lines = netsh wlan show interfaces
    $w = $lines -join "`n"

    $bssid = if ($w -match ':\s*([0-9a-fA-F]{2}(?::[0-9a-fA-F]{2}){5})') { $matches[1] } else { 'NONE' }
    # Skip own adapter physical MAC by preferring AP BSSID line (second MAC if two exist)
    $macMatches = [regex]::Matches($w, ':\s*([0-9a-fA-F]{2}(?::[0-9a-fA-F]{2}){5})')
    if ($macMatches.Count -ge 2) { $bssid = $macMatches[1].Groups[1].Value }

    $band = if ($w -match '((?:2\.4|5|6)\s*GHz)') { $matches[1] } else { '-' }
    $sig  = if ($w -match ':\s*(\d+%)') { $matches[1] } else { '-' }

    # Language-independent: Channel is the line with a pure integer (1..196) after Radio/Band
    $ch = '-'
    $afterBand = $false
    foreach ($l in $lines) {
        if ($l -match '(?:2\.4|5|6)\s*GHz|802\.11') { $afterBand = $true; continue }
        if ($afterBand -and $l -match ':\s*(\d{1,3})\s*$') {
            $num = [int]$matches[1]
            if ($num -ge 1 -and $num -le 196) { $ch = "$num"; break }
        }
    }

    # Language-independent: Receive and Transmit lines always contain "(Mbps)"
    $rateMatches = [regex]::Matches($w, '\(Mbps\)\s*:\s*([0-9.]+)')
    $rx = if ($rateMatches.Count -ge 1) { $rateMatches[0].Groups[1].Value } else { '-' }
    $tx = if ($rateMatches.Count -ge 2) { $rateMatches[1].Groups[1].Value } else { '-' }

    $p = Test-Connection -ComputerName $Gateway -Count 1 -ErrorAction SilentlyContinue
    $ms = if ($p) { "$($p.ResponseTime)ms" } else { "DROP" }

    "$t | $bssid | $band | Ch $ch | $sig | $rx/$tx | $ms" | Tee-Object -FilePath $OutputPath -Append
    Start-Sleep -Seconds $IntervalSeconds
}