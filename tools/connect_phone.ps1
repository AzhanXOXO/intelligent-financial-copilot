# Reconnects the phone over Wi-Fi for adb / flutter run.
#
# Wireless debugging gives a new random port every time the phone reconnects,
# so adb "loses" the phone ("no devices/emulators found"). This script:
#   1. tries the fixed port 5555 (set by `adb tcpip 5555`, lasts until the
#      phone restarts),
#   2. otherwise finds the current port through mDNS and connects to it,
#   3. then switches the phone to port 5555 again, so it stays fixed.
#
# Usage:  .\tools\connect_phone.ps1            (uses the last known IP)
#         .\tools\connect_phone.ps1 192.168.1.20
param([string]$Ip)

$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$state = Join-Path $PSScriptRoot '.phone_ip'
if (-not $Ip -and (Test-Path $state)) { $Ip = (Get-Content $state -Raw).Trim() }

# The same phone listed twice makes adb install fail ("more than one
# device"), so drop the random-port entry once 5555 works.
function Remove-Duplicate {
  (& $adb devices) | Select-String '^(adb-\S+)\s+device$' |
    ForEach-Object { & $adb disconnect $_.Matches[0].Groups[1].Value | Out-Null }
}


# 1. Fixed port.
if ($Ip) {
  $out = & $adb connect "${Ip}:5555" 2>&1
  if ("$out" -match 'connected to') {
    Remove-Duplicate
    Write-Host "Connected on fixed port: ${Ip}:5555" -ForegroundColor Green
    exit 0
  }
}

# 2. Current wireless-debugging port from mDNS.
$service = & $adb mdns services | Select-String '_adb-tls-connect\._tcp\s+([\d\.]+):(\d+)' |
  Select-Object -First 1
if (-not $service) {
  & $adb kill-server | Out-Null
  & $adb start-server | Out-Null
  Start-Sleep 3
  $service = & $adb mdns services | Select-String '_adb-tls-connect\._tcp\s+([\d\.]+):(\d+)' |
    Select-Object -First 1
}
if (-not $service) {
  Write-Host 'Phone not found. On the phone: Settings > Developer options > Wireless debugging must be ON, and the phone and PC on the same Wi-Fi.' -ForegroundColor Yellow
  exit 1
}
$Ip = $service.Matches[0].Groups[1].Value
$port = $service.Matches[0].Groups[2].Value
& $adb connect "${Ip}:${port}" | Out-Null
Set-Content $state $Ip

# 3. Make the port fixed again.
$serial = (& $adb devices) | Select-String "^(\S+)\s+device$" | ForEach-Object { $_.Matches[0].Groups[1].Value } |
  Where-Object { $_ -eq "${Ip}:${port}" -or $_ -like 'adb-*' } | Select-Object -First 1
if ($serial) { & $adb -s $serial tcpip 5555 | Out-Null }
Start-Sleep 3
& $adb connect "${Ip}:5555"
if ("$(& $adb devices)" -match [regex]::Escape("${Ip}:5555")) {
  Remove-Duplicate
  Write-Host "Connected: ${Ip}:5555 (fixed until the phone restarts)" -ForegroundColor Green
} else {
  Write-Host "Connected on ${Ip}:${port}" -ForegroundColor Green
}
