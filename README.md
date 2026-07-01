# LiveHotspot

LiveHotspot is an agent skill/runbook for keeping laptop phone hotspots alive during idle AI, coding, remote terminal, download, or long-running agent work.

It focuses on the client-side case: a laptop connected to an iPhone or Android phone hotspot. Many public "hotspot keepalive" tools solve the opposite problem, where a Windows laptop is hosting a hotspot for other devices.

## Use With An Agent

Send this to a local agent:

```text
Use $livehotspot to fix this laptop's phone hotspot idle disconnect problem.
```

For a weaker agent, send the full copy-paste prompt in:

[assets/agent-prompt.zh.md](assets/agent-prompt.zh.md)

## What It Does

- Detects macOS, Windows, or Linux before acting.
- Reads current network and power state before changing anything.
- Uses transparent user-level mechanisms:
  - macOS: zsh script, user LaunchAgent, `caffeinate`, lightweight network probes, reconnect attempts.
  - Windows: plain PowerShell script, current-user Task Scheduler, `netsh wlan connect`, lightweight network probes.
  - Linux: bash script, NetworkManager/`nmcli`, user systemd service, `systemd-inhibit`, lightweight network probes.
- Avoids antivirus-hostile patterns such as encoded PowerShell, downloaded binaries, hidden persistence, credential access, or global system changes.
- Requires visible verification and uninstall commands.

## Validation Status

- macOS + iPhone hotspot: live-tested on 2026-07-01 with route `172.20.10.1`, local address `172.20.10.x`, `caffeinate`, and a 3-minute stability watch.
- Windows client mode: runbook only; needs real Windows laptop validation.
- Linux client mode: runbook only; needs real NetworkManager laptop validation.

## Files

- [SKILL.md](SKILL.md): skill entrypoint.
- [scripts/macos-livehotspot.sh](scripts/macos-livehotspot.sh): macOS helper script.
- [references/macos.md](references/macos.md): macOS install, verify, uninstall.
- [references/windows.md](references/windows.md): Windows Task Scheduler pattern.
- [references/linux.md](references/linux.md): Linux NetworkManager/systemd pattern.
- [assets/agent-prompt.zh.md](assets/agent-prompt.zh.md): full Chinese copy-paste prompt for generic local agents.

---

# LiveHotspot 中文说明

LiveHotspot，中文可以叫「活热点」。

它解决的是：笔记本连接手机热点之后，一会儿不用就自动断连，导致 AI agent、远程终端、下载任务、代码任务跑到一半断网。

默认场景是「笔记本连手机热点」。这和很多 GitHub 上的「Windows 电脑自己开热点给别人用」不是一回事。

## 给 Agent 发送这一句

```text
请使用 $livehotspot，防止这台笔记本连接手机热点后一会儿不用就自动断连。
```

如果对方 agent 比较弱，直接把这份完整中文提示发给它：

[assets/agent-prompt.zh.md](assets/agent-prompt.zh.md)

## 它会做什么

- 先识别当前系统：macOS / Windows / Linux。
- 先读取当前默认网关、Wi-Fi 接口、SSID/IP、电源睡眠状态和已有后台服务。
- macOS 走 zsh + LaunchAgent + `caffeinate` + 轻量网络探测 + 掉线重连。
- Windows 走 PowerShell 明文脚本 + 当前用户 Task Scheduler + `netsh wlan connect`。
- Linux 走 bash + NetworkManager/`nmcli` + systemd user service + `systemd-inhibit`。
- 不下载陌生二进制，不用 `curl | sh`，不用 base64/EncodedCommand，不读取 cookie/session/密码，不碰凭据。
- 完成后必须给日志路径、服务状态、停止命令、卸载命令，并做短时间观察验证。

## 当前测试状态

- macOS + iPhone 热点：已实测。识别到 `172.20.10.1 / 172.20.10.x`，`caffeinate` 正常，3 分钟观察不断线。
- Windows：已有通用方案，但还没在 Windows 实机验证。
- Linux：已有通用方案，但还没在 Linux 实机验证。

## 安装方式

这是一个 agent skill/runbook，不是普通一键安装包。

给你的本地 agent 发送：

```text
Use $livehotspot to fix this laptop's phone hotspot idle disconnect problem.
```

或者直接把 [assets/agent-prompt.zh.md](assets/agent-prompt.zh.md) 里的整段中文发给它。
