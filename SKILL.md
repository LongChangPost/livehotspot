---
name: livehotspot
description: Diagnose and stabilize laptops that disconnect from phone/mobile hotspots during idle AI, coding, download, remote terminal, or long-running agent work. Use when a user says a MacBook, Windows laptop, or Linux laptop loses an iPhone/Android/phone hotspot after being idle, asks to keep a hotspot alive, wants a copy-paste prompt for another local agent, wants a low-risk keepalive/reconnect workflow, or needs OS-specific launchd/Task Scheduler/systemd guidance without suspicious binaries or antivirus-hostile behavior.
---

# LiveHotspot

## Operating Model

Treat hotspot instability as a layered problem:

1. Phone hotspot host policy: the phone may turn off or de-prioritize an idle hotspot to save battery, data, or reduce exposure.
2. Laptop sleep policy: the laptop may idle sleep, disk sleep, or suspend network activity during long-running work.
3. Wi-Fi power policy: the adapter or NetworkManager/Windows/macOS Wi-Fi stack may enter power-save behavior.
4. Reconnect policy: after a drop, the OS may not automatically rejoin an Instant Hotspot or saved phone SSID.

Use the smallest transparent fix that handles the live machine. Prefer native commands, user-level schedulers, readable scripts, logs, and simple rollback commands. Avoid compiled binaries, obfuscation, credential scraping, browser/session access, stealth persistence, hidden-window tricks, global power changes, or admin escalation unless the user explicitly approves.

Do not oversell this as a magic network optimizer. For simple idle-timeout cases, the core primitive is just a lightweight heartbeat: touch the gateway or a connectivity-check URL often enough that the phone hotspot does not classify the laptop as idle. If the user's agent already does real network work every few minutes and the laptop stays awake, a persistent LiveHotspot service may be unnecessary.

This skill must work in two modes:

- Direct execution mode: the current agent diagnoses and installs the fix on the live machine.
- Delegation mode: the current agent gives the user a single copy-paste prompt from `assets/agent-prompt.zh.md` so a weaker local agent can execute the workflow.

## Workflow

1. Confirm OS and hotspot role.
   - Client mode: laptop connects to a phone hotspot. This is the default for this skill.
   - Host mode: laptop creates a hotspot for other devices. Use the OS-specific notes in `references/windows.md` or `references/linux.md`; do not apply client assumptions blindly.

2. Inspect current state before changing anything.
   - macOS: `route -n get default`, `ipconfig getifaddr en0`, `networksetup -getairportnetwork en0`, `pmset -g assertions`.
   - Windows: `netsh wlan show interfaces`, `ipconfig`, `powercfg /requests`.
   - Linux: `nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev`, `ip route`, `systemd-inhibit --list`.

3. Try or preserve the minimal heartbeat path first.
   - If the agent already has a reliable network heartbeat every few minutes and sleep is already inhibited, document that this may be enough.
   - If the machine only needs idle traffic, use lightweight gateway/connectivity probes before installing heavier reconnect logic.
   - Use 60 seconds as the boring default interval. Treat 10 seconds as aggressive mode for already-failing hotspots, not the public default.

4. Classify the likely failure layer.
   - If the laptop sleeps or suspends: fix sleep/inhibit first.
   - If route/IP vanish while the laptop stays awake: add reconnect attempts.
   - If the phone hotspot disappears: ask the user to keep the phone hotspot page visible once, enable compatibility options if available, or prefer USB tethering.
   - If traffic is too quiet: add lightweight, timestamped gateway and connectivity probes.

5. Choose the OS path.
   - macOS: use `scripts/macos-livehotspot.sh` plus a user LaunchAgent. Read `references/macos.md`.
   - Windows: use a user Task Scheduler action that runs a transparent PowerShell script. Read `references/windows.md`.
   - Linux: use NetworkManager plus a user systemd service/timer when available. Read `references/linux.md`.

6. Keep AV and security posture boring.
   - Store scripts in a normal user directory with ASCII paths.
   - Log to a normal user log path.
   - Do not use `curl | sh`, base64 payloads, encoded PowerShell commands, registry Run keys, LaunchDaemons, root services, browser automation, or credential APIs.
   - Prefer user-visible command lines and documented OS APIs.
   - Include uninstall commands in the final answer.

7. Verify with evidence.
   - Show the user the service state, process/assertion evidence, latest log lines, and a short time-window stability check.
   - If testing cannot run on the current OS, say so and provide a dry-run/syntax check instead.

## Copy-paste Agent Prompt

When the user wants another agent to use this capability, return the text in `assets/agent-prompt.zh.md`. Do not summarize away its safety rules; the point is to give a weaker agent a complete, explicit runbook.

## Decision Points

- If the hotspot is an iPhone on macOS, detect it by route/gateway and the `172.20.10.x` address pattern instead of SSID alone; Instant Hotspot often reports no AirPort association while routing still works.
- If the connection still drops after keepalive, add reconnect attempts to known SSIDs, then consider USB tethering as the next more reliable transport.
- If the user is on battery and wants long runtime, use adaptive sleep prevention. On macOS the bundled script defaults to `LEO_LIVEHOTSPOT_PREVENT_SLEEP=auto`: prevent sleep while on the hotspot and for a short reconnect grace period, not forever.
- If a corporate antivirus/EDR is present, keep scripts especially plain: no encoded commands, no downloaded dependencies, no hidden scheduled task, no privilege escalation.
- Do not present LiveHotspot as replacing OS features. Position it as a cross-system runbook that stitches together existing sleep, network probe, and reconnect mechanisms for a specific long-running-agent hotspot use case.

## Bundled Resources

- `scripts/macos-livehotspot.sh`: generic macOS client-side keepalive/reconnect loop adapted from a live iPhone hotspot fix.
- `references/macos.md`: LaunchAgent install/verify/uninstall pattern.
- `references/windows.md`: PowerShell and Task Scheduler pattern for Windows laptops.
- `references/linux.md`: NetworkManager and user systemd pattern for Linux laptops.
- `references/research.md`: notes from public GitHub/web research and what not to reuse blindly.
- `assets/agent-prompt.zh.md`: Chinese copy-paste prompt for generic local agents, including safety rules, OS routing, verification, and rollback requirements.
