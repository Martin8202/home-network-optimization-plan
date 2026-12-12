<#
.SYNOPSIS
    Wi-Fi 全屋漫遊與訊號走動測試紀錄腳本（支援繁體中文／英文 Windows）
.DESCRIPTION
    每 2 秒擷取一次目前連線的 Wi-Fi BSSID、頻段、頻道、訊號強度、
    接收／傳輸協商速率，以及對預設閘道（預設 192.168.1.1）的 Ping 延遲與掉包狀態，
    即時顯示於終端機並同步輸出至文字檔，方便事後分析跨房漫遊切換與訊號死角。
.EXAMPLE
    .\wifi_walk_test.ps1
    .\wifi_walk_test.ps1 -Gateway "192.168.1.1" -IntervalSeconds 2
#>

param(
    [string]$Gateway = "192.168.1.1",
    [int]$IntervalSeconds = 2,
    [string]$OutputPath = "$env:USERPROFILE\Desktop\wifi_walk_test.txt"
)

$header = "Time | BSSID | Band | Ch | Signal | Rx/Tx(Mbps) | PingGW"
Write-Host "開始 Wi-Fi 走動測試（按 Ctrl+C 停止），紀錄檔將存至：$OutputPath" -ForegroundColor Cyan
$header | Tee-Object -FilePath $OutputPath

while ($true) {
    $t = Get-Date -Format "HH:mm:ss"
    $w = (netsh wlan show interfaces) -join "`n"

    $bssid = if ($w -match '(?:AP BSSID|BSSID)\s*:\s*([0-9a-fA-F:]{17})') { $matches[1] } else { 'NONE' }
    $band  = if ($w -match '(?:Band|頻帶)\s*:\s*([^\r\n]+)') { $matches[1].Trim() } else { '-' }
    $ch    = if ($w -match '(?:Channel|頻道)\s*:\s*(\d+)') { $matches[1] } else { '-' }
    $sig   = if ($w -match '(?:Signal|訊號)\s*:\s*(\d+%)') { $matches[1] } else { '-' }
    $rx    = if ($w -match '(?:Receive rate \(Mbps\)|接收速率 \(Mbps\))\s*:\s*(\S+)') { $matches[1] } else { '-' }
    $tx    = if ($w -match '(?:Transmit rate \(Mbps\)|傳輸速率 \(Mbps\))\s*:\s*(\S+)') { $matches[1] } else { '-' }

    $p = Test-Connection -ComputerName $Gateway -Count 1 -ErrorAction SilentlyContinue
    $ms = if ($p) { "$($p.ResponseTime)ms" } else { "DROP" }

    "$t | $bssid | $band | Ch $ch | $sig | $rx/$tx | $ms" | Tee-Object -FilePath $OutputPath -Append
    Start-Sleep -Seconds $IntervalSeconds
}
