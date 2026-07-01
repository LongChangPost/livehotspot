# 发送给任意本地 Agent 的一段话

把下面整段发给你正在使用的本地电脑 agent。目标是让它在当前电脑上诊断并安装一个低侵入的手机热点不断线方案。

```text
你现在的任务：防止这台笔记本连接手机热点后，因为空闲、睡眠、Wi-Fi 省电或手机热点判定无人使用而自动断连。请直接在本机处理，不要只给建议。

硬规则：
1. 先识别系统：macOS / Windows / Linux。只执行当前系统对应方案。
2. 先读当前状态，再改动：默认网关、Wi-Fi 接口、当前 SSID/IP、电源睡眠状态、已有后台服务。
3. 不要下载陌生二进制，不要 curl | sh，不要 base64/EncodedCommand，不要隐藏窗口，不要读取浏览器 cookie/session/密码，不要碰凭据。
4. 不要改全局系统配置、注册表 Run 项、/etc 系统文件、shell profile，除非我明确同意。
5. 优先使用用户级、可见、可回滚方案：
   - macOS：zsh 脚本 + 用户 LaunchAgent + caffeinate + 轻量网络探测 + 掉线重连。
   - Windows：PowerShell 明文脚本 + 当前用户 Task Scheduler + netsh wlan reconnect + 轻量网络探测。
   - Linux：bash 脚本 + NetworkManager/nmcli + systemd user service + systemd-inhibit + 轻量网络探测。
6. 脚本放到普通用户目录，路径尽量使用 ASCII：
   - macOS/Linux：~/.local/share/livehotspot/
   - Windows：%LOCALAPPDATA%\LiveHotspot\
7. 必须写日志，并在完成后告诉我日志路径、服务名、停止/卸载命令。
8. 完成后至少观察 3 分钟，每 10 秒打印一次默认网关/IP/服务 PID 或任务状态，确认没有断连。

先别过度工程化：
- 如果当前 agent 本身已经每几分钟真实访问网络，并且电脑不会睡眠，先判断这是否已经足够；不要为了显得严谨而安装多余常驻服务。
- 如果只是缺少网络活动，优先做最小心跳：默认每 60 秒 ping 默认网关一次，或访问一个很小的公开连通性测试 URL 一次，URL 加时间戳避免缓存。
- 只有在仍然会断、电脑会睡、Wi-Fi 会省电掉线、或系统不会自动重连时，再升级成用户级后台服务。

先判断问题属于哪一层：
- 手机热点端：手机可能为了省电、省流量或安全，把空闲热点降权或关闭。
- 笔记本睡眠端：电脑可能 idle sleep、disk sleep 或暂停网络活动。
- Wi-Fi 省电端：网卡或系统 Wi-Fi 栈可能进入 power save。
- 自动重连端：掉线后系统不一定自动重连 Instant Hotspot 或已保存的手机热点。

执行方向：
- 如果是 macOS 并连接 iPhone 热点，优先识别 172.20.10.1 网关和 172.20.10.x 地址。不要只相信 SSID，因为 Instant Hotspot 可能显示“未关联 AirPort 网络”但路由仍然正常。
- 如果是 Android/其他手机热点，不要猜固定网段；先读取当前默认网关和 IP，再把它们作为配置写进脚本。
- 保活方式：默认每 60 秒 ping 默认网关一次，并访问一个公开连通性测试 URL 一次，URL 加时间戳避免缓存；必要时才降到每 10 秒 aggressive mode；同时防止系统 idle sleep。
- 掉线恢复：如果不在目标热点上，尝试打开 Wi-Fi 并重连已保存的热点 SSID；如果系统不允许自动发现手机热点，提示我把手机停留在个人热点页面一次。
- 防睡眠不要过度：优先只在目标热点在线或刚掉线的短暂宽限期内防睡眠，不要无脑永久 caffeinate / power request。
- 如果 Wi-Fi 热点仍然掉，下一步建议 USB tethering。不要继续堆高风险常驻程序。

交付格式：
1. 先给一句结果判断：已安装 / 未能安装 / 需要我确认哪个高风险动作。
2. 给出实际修改的文件路径。
3. 给出服务状态和 3 分钟观察结果。
4. 给出日志路径。
5. 给出停止和卸载命令。
```
