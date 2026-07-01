# Research Notes

Checked public web/GitHub on 2026-07-01.

## Closest Existing Projects

- `markusdr/fix-apple-hotspot`: macOS script for connecting a Mac to an iPhone Personal Hotspot. Useful ideas: make iPhone hotspot discoverable, restart network path when macOS fails to join, document IPv6 as a possible instability factor. It is macOS-specific and more connection-fix oriented than idle keepalive/reconnect.
- `primaryobjects` Windows Mobile Hotspot keepalive gist: PowerShell/batch pattern for keeping a Windows-hosted Mobile Hotspot on. Useful for host-mode Windows, not the same as a laptop connected to a phone hotspot.
- `ashvin-bhuttoo/PersistentHotspot`: Windows tray app to keep Windows Mobile Hotspot on. Host-mode Windows, compiled C# app, not ideal for AV-minimal client keepalive.
- `OP-EX/Automatically-Keep-Mobile-Hotspot-Alive-Windows10-11`: Windows Task Scheduler approach for Windows Mobile Hotspot. Useful scheduler pattern, but focused on host-mode.
- `stigoleg/keep-alive`: cross-platform utility to prevent sleep. Useful conceptually, but it does not specifically diagnose phone hotspot routing, keepalive traffic, or reconnect SSIDs.
- Composio `awesome-codex-skills`: public Codex skills list. No hotspot/wifi keepalive skill was found in the list at review time.

## Design Implications

- A useful Codex skill should not be a single opaque binary. It should diagnose OS/network state, then generate/install the smallest transparent native script for that system.
- Keep client-mode and host-mode separate. Many "hotspot keepalive" repos mean "keep Windows laptop hotspot on", while this skill's default is "keep laptop connected to phone hotspot".
- Prefer user-level launchd, Task Scheduler, or systemd user services.
- Avoid AV-hostile patterns: `-EncodedCommand`, downloaded payloads, base64, hidden windows, registry Run persistence, privilege escalation, compiled unknown binaries, or credential access.
- Always provide uninstall commands and visible verification.

## Validation Status

- macOS/iPhone hotspot: live-tested on 2026-07-01 with route `172.20.10.1`, local address `172.20.10.x`, `caffeinate`, LaunchAgent-style keepalive, and a 3-minute stability watch.
- Windows client mode: runbook only; validate on a Windows laptop before claiming production readiness.
- Linux client mode: runbook only; validate on a NetworkManager laptop before claiming production readiness.

## Source Pointers

- https://github.com/markusdr/fix-apple-hotspot
- https://gist.github.com/primaryobjects/ce8c7173ff9c6a453cda336aa2e3ff5c
- https://github.com/ashvin-bhuttoo/PersistentHotspot
- https://github.com/OP-EX/Automatically-Keep-Mobile-Hotspot-Alive-Windows10-11
- https://github.com/stigoleg/keep-alive
- https://github.com/ComposioHQ/awesome-codex-skills
- https://forum.restic.net/t/pause-while-connected-to-mobile-hotspot/7138
