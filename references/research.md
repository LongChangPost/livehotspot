# Research Notes

Checked public web/GitHub on 2026-07-01.

## Closest Existing Projects

- `markusdr/fix-apple-hotspot`: macOS script for connecting a Mac to an iPhone Personal Hotspot. Useful ideas: make iPhone hotspot discoverable, restart network path when macOS fails to join, document IPv6 as a possible instability factor. It is macOS-specific and more connection-fix oriented than idle keepalive/reconnect.
- `primaryobjects` Windows Mobile Hotspot keepalive gist: PowerShell/batch pattern for keeping a Windows-hosted Mobile Hotspot on. Useful for host-mode Windows, not the same as a laptop connected to a phone hotspot.
- `ashvin-bhuttoo/PersistentHotspot`: Windows tray app to keep Windows Mobile Hotspot on. Host-mode Windows, compiled C# app, not ideal for AV-minimal client keepalive.
- `OP-EX/Automatically-Keep-Mobile-Hotspot-Alive-Windows10-11`: Windows Task Scheduler approach for Windows Mobile Hotspot. Useful scheduler pattern, but focused on host-mode.
- `stigoleg/keep-alive`: cross-platform utility to prevent sleep. Useful conceptually, but it does not specifically diagnose phone hotspot routing, keepalive traffic, or reconnect SSIDs.
- Composio `awesome-codex-skills`: public Codex skills list. No hotspot/wifi keepalive skill was found in the list at review time.

## Common Public Workarounds

- Official Apple guidance covers Personal Hotspot reconnect basics: enable Allow Others to Join, try Maximize Compatibility on newer iPhones, stay on the Personal Hotspot screen until the other device connects, and use USB tethering when Wi-Fi is unreliable. It does not provide an "always keep hotspot alive" switch.
- Official Android Instant Hotspot guidance says the hotspot automatically turns off when no device is connected. That confirms phone-side idle policy exists at least for some Android flows.
- Windows and Linux official docs expose laptop-side power tools (`powercfg`, NetworkManager Wi-Fi powersave), but those only cover the client laptop layer.
- Community workarounds are scattered: disable iPhone Auto-Lock, keep the hotspot page visible, pair over Bluetooth, connect another device, disable Wi-Fi power saving, run a periodic ping/HTTP request, or re-trigger reconnect via scripts.
- Heartbeat is not guaranteed. A Manjaro/iPhone thread reports users trying ping/HTTP GET loops and still seeing drops, which is why LiveHotspot should include sleep and reconnect handling plus USB fallback instead of claiming "traffic alone fixes everything."

## Design Implications

- A useful Codex skill should not be a single opaque binary. It should diagnose OS/network state, then generate/install the smallest transparent native script for that system.
- The demand is real but niche: ordinary browsing usually generates enough activity, while long-running AI agents, SSH sessions, and background downloads can look idle from the phone hotspot's perspective.
- For pure idle-timeout failures, heartbeat is the core primitive. A gateway ping or tiny connectivity check every 60-300 seconds may be enough if the laptop stays awake and the OS reconnects reliably.
- A persistent service is justified only when the heartbeat needs to survive unattended agent work, prevent laptop sleep, log evidence, or recover from route/SSID drops. Do not present it as necessary for every hotspot user.
- Built-in laptop settings only cover part of the problem. Sleep inhibitors, Wi-Fi power settings, and reconnect profiles cannot fully control phone-side hotspot idle behavior.
- Keep client-mode and host-mode separate. Many "hotspot keepalive" repos mean "keep Windows laptop hotspot on", while this skill's default is "keep laptop connected to phone hotspot".
- Prefer user-level launchd, Task Scheduler, or systemd user services.
- Avoid AV-hostile patterns: `-EncodedCommand`, downloaded payloads, base64, hidden windows, registry Run persistence, privilege escalation, compiled unknown binaries, or credential access.
- Always provide uninstall commands and visible verification.
- Prefer USB tethering as the reliability fallback when Wi-Fi hotspot policy remains unstable.

## Pain Model

1. Phone hotspot host policy: the phone may stop advertising or de-prioritize idle hotspot connections for battery/data/security reasons.
2. Laptop sleep policy: the laptop may idle sleep, disk sleep, or pause network activity.
3. Wi-Fi power policy: the adapter or OS Wi-Fi stack may enter power saving.
4. Reconnect policy: after a drop, the OS may not rejoin an Instant Hotspot or saved SSID automatically.

## Validation Status

- macOS/iPhone hotspot: live-tested on 2026-07-01 with route `172.20.10.1`, local address `172.20.10.x`, `caffeinate`, LaunchAgent-style keepalive, and a 3-minute stability watch.
- Windows client mode: runbook only; validate on a Windows laptop before claiming production readiness.
- Linux client mode: runbook only; validate on a NetworkManager laptop before claiming production readiness.

## Source Pointers

- https://support.apple.com/en-us/119837
- https://support.google.com/android/answer/14993633
- https://support.microsoft.com/en-us/windows/experience/connectivity-networking/fix-wi-fi-connection-issues-in-windows
- https://learn.microsoft.com/en-us/windows-hardware/design/device-experiences/powercfg-command-line-options
- https://documentation.ubuntu.com/core/explanation/system-snaps/network-manager/how-to-guides/configure-the-snap/wifi-powersave/
- https://apple.stackexchange.com/questions/332984/personal-hotspot-not-staying-connected
- https://forum.manjaro.org/t/iphone-wifi-hotspot-drops-every-15-min-or-so/43782
- https://discussions.apple.com/thread/254663167
- https://www.reddit.com/r/iphone/comments/170i24n/your_iphones_hotspot_keep_disconnecting_i_think_i/
- https://github.com/markusdr/fix-apple-hotspot
- https://gist.github.com/primaryobjects/ce8c7173ff9c6a453cda336aa2e3ff5c
- https://github.com/ashvin-bhuttoo/PersistentHotspot
- https://github.com/OP-EX/Automatically-Keep-Mobile-Hotspot-Alive-Windows10-11
- https://github.com/stigoleg/keep-alive
- https://github.com/ComposioHQ/awesome-codex-skills
- https://forum.restic.net/t/pause-while-connected-to-mobile-hotspot/7138
