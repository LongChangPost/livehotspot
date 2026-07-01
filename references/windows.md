# Windows Client LiveHotspot

Use this when a Windows laptop connects to a phone hotspot and disconnects during idle work. If the Windows laptop is the hotspot host, do not use this client workflow; see "Host-mode note" below.

## Inspect

Run in PowerShell:

```powershell
netsh wlan show interfaces
ipconfig
powercfg /requests
Get-NetIPConfiguration | Format-Table -AutoSize
```

Capture the hotspot SSID from `netsh wlan show interfaces`. For iPhone/Android hotspots, the default gateway varies; do not assume the macOS `172.20.10.1` pattern.

## Decision Notes

Windows has useful built-in pieces, but they are partial:

- `powercfg /requests` and sleep settings can show or prevent laptop sleep.
- Wi-Fi adapter power management can affect idle disconnects, but changing device settings may require admin approval.
- `netsh wlan connect` can rejoin a saved SSID, but it cannot force the phone to keep broadcasting a hotspot.
- If the phone-side hotspot policy still wins, prefer USB tethering over increasingly aggressive background tasks.
- If an agent already makes real network calls every few minutes and the laptop does not sleep, do not install a Scheduled Task just for optics.

## Low-risk Client Script Pattern

Prefer a plain `.ps1` stored under the user's profile, run by a user-level Scheduled Task. Avoid encoded commands, downloaded code, hidden EXEs, registry Run keys, or "run with highest privileges" unless explicitly needed.

Template:

```powershell
param(
  [string]$Ssid = "",
  [int]$IntervalSeconds = 60,
  [string]$ProbeUrl = "https://www.msftconnecttest.com/connecttest.txt"
)

$ErrorActionPreference = "SilentlyContinue"
$LogDir = Join-Path $env:LOCALAPPDATA "LiveHotspot"
$LogFile = Join-Path $LogDir "keepalive.log"
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

function Log($Message) {
  $line = "$(Get-Date -Format o) livehotspot: $Message"
  Add-Content -Path $LogFile -Value $line
}

function Get-WlanSsid {
  $raw = netsh wlan show interfaces
  foreach ($line in $raw) {
    if ($line -match "^\s*SSID\s*:\s*(.+)$" -and $line -notmatch "BSSID") {
      return $Matches[1].Trim()
    }
  }
  return ""
}

function Get-DefaultGateway {
  $cfg = Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway -ne $null } | Select-Object -First 1
  if ($cfg) { return $cfg.IPv4DefaultGateway.NextHop }
  return ""
}

function Touch-Network {
  $gateway = Get-DefaultGateway
  if ($gateway) { Test-Connection -ComputerName $gateway -Count 1 -Quiet | Out-Null }
  try {
    Invoke-WebRequest -UseBasicParsing -Uri "$ProbeUrl?keepalive=$(Get-Date -UFormat %s)" -TimeoutSec 5 | Out-Null
    return $true
  } catch {
    return $false
  }
}

Log "started"
while ($true) {
  $current = Get-WlanSsid
  if ($Ssid -and $current -ne $Ssid) {
    Log "not on target ssid current=$current target=$Ssid; trying reconnect"
    netsh wlan connect name="$Ssid" | Out-Null
  }
  if (-not (Touch-Network)) {
    Log "probe failed"
    if ($Ssid) { netsh wlan connect name="$Ssid" | Out-Null }
  }
  Start-Sleep -Seconds $IntervalSeconds
}
```

## Scheduled Task

Use a normal user task:

```powershell
$Script = "$env:LOCALAPPDATA\LiveHotspot\keepalive.ps1"
$Action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -File `"$Script`" -Ssid `"YOUR_HOTSPOT_SSID`""
$Trigger = New-ScheduledTaskTrigger -AtLogOn
$Settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName "LiveHotspot" -Action $Action -Trigger $Trigger -Settings $Settings -Description "Keep phone hotspot connection active with transparent probes"
Start-ScheduledTask -TaskName "LiveHotspot"
```

If Execution Policy blocks local scripts, prefer a one-time explicit local unblock rather than `-EncodedCommand`:

```powershell
Unblock-File "$env:LOCALAPPDATA\LiveHotspot\keepalive.ps1"
```

## Verify

```powershell
Get-ScheduledTask -TaskName "LiveHotspot" | Format-List *
Get-ScheduledTaskInfo -TaskName "LiveHotspot"
Get-Process powershell | Select-Object Id,StartTime,Path
Get-Content "$env:LOCALAPPDATA\LiveHotspot\keepalive.log" -Tail 50
netsh wlan show interfaces
```

## Uninstall

```powershell
Stop-ScheduledTask -TaskName "LiveHotspot" -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName "LiveHotspot" -Confirm:$false
Remove-Item "$env:LOCALAPPDATA\LiveHotspot" -Recurse -Force
```

## Host-mode note

If the Windows laptop is sharing its own mobile hotspot to other devices, this is a different problem. Public projects often use Task Scheduler plus PowerShell to re-enable Windows Mobile Hotspot when Windows turns it off. Confirm the role before applying that approach.
