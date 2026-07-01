# LiveHotspot

LiveHotspot is an agent skill/runbook for keeping laptop phone hotspots alive during idle AI, coding, remote terminal, download, or long-running agent work.

It focuses on the client-side case: a laptop connected to an iPhone or Android phone hotspot. Many public "hotspot keepalive" tools solve the opposite problem, where a Windows laptop is hosting a hotspot for other devices.

## Why This Exists

Laptops already have sleep and Wi-Fi power settings, but those settings do not fully control a phone hotspot. Hotspot drops usually come from four layers:

1. Phone hotspot host policy: the phone may stop advertising or de-prioritize an idle hotspot to save battery, data, or reduce exposure.
2. Laptop sleep policy: the laptop may idle sleep or suspend network activity during long-running work.
3. Wi-Fi power policy: the adapter or OS Wi-Fi stack may enter power-save behavior.
4. Reconnect policy: after a drop, the OS may not automatically rejoin an Instant Hotspot or saved phone SSID.

LiveHotspot does not claim to replace OS features. It gives an agent a low-risk runbook that stitches together inspection, sleep inhibition, lightweight traffic, reconnect attempts, verification, and rollback.

For the most reliable transport, use USB tethering. LiveHotspot is for the more convenient Wi-Fi hotspot path.

## When This Is Overkill

For the simplest version of this problem, the fix really is just a heartbeat: every few minutes, touch the hotspot gateway or a tiny connectivity-check URL so the phone does not treat the laptop as idle.

Do not install a persistent service if all of these are true:

1. Your agent already performs real network work every few minutes.
2. The laptop is already prevented from sleeping during the task.
3. The OS reliably reconnects to the phone hotspot after brief drops.

Use LiveHotspot when one of those assumptions fails. Its value is not the heartbeat alone; it is the small cross-OS runbook around that heartbeat: inspect first, keep the laptop awake only when needed, reconnect saved hotspots, log evidence, and provide rollback.

The macOS helper defaults to a 60-second heartbeat while on the configured hotspot. A 10-second interval is available as aggressive mode for already-failing hotspots, but it is not the default public posture.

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
  - macOS: zsh script, user LaunchAgent, adaptive `caffeinate`, lightweight network probes, reconnect attempts.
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
- [assets/social/](assets/social/): optional X/Twitter cover images for sharing the project.

---

# LiveHotspot 中文说明

LiveHotspot，中文可以叫「活热点」。

它解决的是：笔记本连接手机热点之后，一会儿不用就自动断连，导致 AI agent、远程终端、下载任务、代码任务跑到一半断网。

默认场景是「笔记本连手机热点」。这和很多 GitHub 上的「Windows 电脑自己开热点给别人用」不是一回事。

## 为什么系统自带功能不够

笔记本自己确实有防睡眠、网卡省电、自动重连等功能，但手机热点断连不是单点问题，通常有四层：

1. 手机热点端：手机为了省电、省流量或降低暴露面，会把空闲热点降权或关掉。
2. 笔记本睡眠端：电脑自己 idle sleep、disk sleep 或暂停网络活动。
3. Wi-Fi 省电端：网卡或系统 Wi-Fi 栈进入省电状态。
4. 自动重连端：断开以后，系统不一定会自动重连 Instant Hotspot 或已保存的手机热点。

LiveHotspot 不是替代系统功能的一键神器。它是给 agent 用的低侵入 runbook：先诊断，再组合防睡眠、轻量流量、掉线重连、验证和回滚。

最可靠的最终方案仍然是 USB tethering。LiveHotspot 解决的是更方便但更容易断的 Wi-Fi 手机热点路径。

## 什么时候这是多余的

最简单的断热点，本质上就是心跳问题：每隔几分钟碰一下热点网关，或者访问一个很小的连通性测试 URL，让手机不要把笔记本判断成“没人用”。

如果下面三件事都成立，就不用装完整常驻服务：

1. 你的 agent 本身已经每隔几分钟真实使用网络。
2. 笔记本在任务期间不会睡眠。
3. 短暂掉线后系统能稳定自动重连手机热点。

LiveHotspot 的价值不是把“心跳”包装得很神秘，而是把心跳周边的几个真实坑串起来：先检查、按需防睡眠、掉线重连、留日志、给回滚。

公开版默认在目标热点上每 60 秒探测一次。10 秒只作为 aggressive mode，给已经实测会掉的热点用，不作为默认姿态。

## 给 Agent 发送这一句

```text
请使用 $livehotspot，防止这台笔记本连接手机热点后一会儿不用就自动断连。
```

如果对方 agent 比较弱，直接把这份完整中文提示发给它：

[assets/agent-prompt.zh.md](assets/agent-prompt.zh.md)

## 它会做什么

- 先识别当前系统：macOS / Windows / Linux。
- 先读取当前默认网关、Wi-Fi 接口、SSID/IP、电源睡眠状态和已有后台服务。
- macOS 走 zsh + LaunchAgent + 自适应 `caffeinate` + 轻量网络探测 + 掉线重连。
- Windows 走 PowerShell 明文脚本 + 当前用户 Task Scheduler + `netsh wlan connect`。
- Linux 走 bash + NetworkManager/`nmcli` + systemd user service + `systemd-inhibit`。
- 不下载陌生二进制，不用 `curl | sh`，不用 base64/EncodedCommand，不读取 cookie/session/密码，不碰凭据。
- 完成后必须给日志路径、服务状态、停止命令、卸载命令，并做短时间观察验证。

## 当前测试状态

- macOS + iPhone 热点：已实测。识别到 `172.20.10.1 / 172.20.10.x`，`caffeinate` 正常，3 分钟观察不断线。
- Windows：已有通用方案，但还没在 Windows 实机验证。
- Linux：已有通用方案，但还没在 Linux 实机验证。
- X/Twitter 配图在 [assets/social/](assets/social/)。

## 安装方式

这是一个 agent skill/runbook，不是普通一键安装包。

给你的本地 agent 发送：

```text
Use $livehotspot to fix this laptop's phone hotspot idle disconnect problem.
```

或者直接把 [assets/agent-prompt.zh.md](assets/agent-prompt.zh.md) 里的整段中文发给它。
