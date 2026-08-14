  ## 可行性判断

  - 做成 DankBar 中央胶囊 + 标准 popout：9/10
  - 做成真正独立、顶部居中、可伸缩的灵动岛：7–8/10
  - 完整复刻 ActivSpot 的所有功能：可行，但需要分阶段实施

  真正的灵动岛需要独立的 layer-shell PanelWindow。ActivSpot 正是这样实现的，见 /home/tz/Downloads/github/DankMaterialShell/quickshell/dms-plugins/ActivSpot/scripts/quickshell/DynamicIsland.qml:13。

  ## 我对 ActivSpot 的理解

  ActivSpot 并不是普通插件，而是一套完整的独立 Quickshell/Hyprland 桌面配置：

  - 分别启动 Main、TopBar、DynamicIsland、Launcher、Clipboard 等多个 Quickshell 进程，见 /home/tz/Downloads/github/DankMaterialShell/quickshell/dms-plugins/ActivSpot/scripts/qs_manager.sh:113。
  - 组件通过 /tmp/qs_* 文件和 inotifywait 通信。
  - 灵动岛维护时钟、音乐、通知、音量、天气、VPN、Discord 通话、录屏等状态。
  - 折叠内容具有优先级，通知和 OSD 可以临时覆盖当前页面。
  - 展开时动态改变宽度、高度、圆角、输入区域和键盘焦点，见 /home/tz/Downloads/github/DankMaterialShell/quickshell/dms-plugins/ActivSpot/scripts/quickshell/DynamicIsland.qml:600。

  因此不能简单把它的 1488 行 DynamicIsland.qml 改个根组件就变成 DMS 插件。

  ## 推荐的 DMS 架构

  建议做成 composite 插件：

  DankIsland/
  ├── plugin.json
  ├── DankIslandDaemon.qml
  ├── DankIslandWidget.qml       # 可选：栏内开关或占位
  ├── DankIslandSettings.qml
  ├── Surfaces/
  │   └── IslandWindow.qml
  ├── Collapsed/
  ├── Pages/
  └── State/

  其中：

  - daemon surface 负责全局状态和创建每屏 PanelWindow
  - widget surface 可作为 DankBar 入口、启停开关或中央栏占位
  - IslandWindow.qml 负责真正的顶部灵动岛
  - 不应使用 desktop surface，因为它由桌面小组件系统管理位置、尺寸和 Bottom/Background 层级

  DMS 当前只正式支持 widget / desktop / daemon / launcher 四类 surface，见 /home/tz/Downloads/github/DankMaterialShell/quickshell/Services/PluginService.qml:217。虽然没有正式的 overlay 类型，但 daemon 会被常驻实例化，见 /home/tz/
  Downloads/github/DankMaterialShell/quickshell/Services/PluginService.qml:451，而 DMS 本身也大量使用 Item 持有独立 PanelWindow 的结构。因此 daemon 内创建灵动岛窗口在技术上是成立的，但需要先验证 reload/unload 生命周期。

  ## 可直接替换为 DMS 原生服务的部分

   ActivSpot                       DMS 原生替代
  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
   playerctl、MPRIS 轮询           /home/tz/Downloads/github/DankMaterialShell/quickshell/Services/MprisController.qml:45
  ──────────────────────────────  ────────────────────────────────────────────────────────────────────────────────────────────
   pactl 音量轮询                  /home/tz/Downloads/github/DankMaterialShell/quickshell/Services/AudioService.qml:16
  ──────────────────────────────  ────────────────────────────────────────────────────────────────────────────────────────────
   自建通知服务器和历史文件        /home/tz/Downloads/github/DankMaterialShell/quickshell/Services/NotificationService.qml:16
  ──────────────────────────────  ────────────────────────────────────────────────────────────────────────────────────────────
   天气 shell 脚本                 /home/tz/Downloads/github/DankMaterialShell/quickshell/Services/WeatherService.qml:16
  ──────────────────────────────  ────────────────────────────────────────────────────────────────────────────────────────────
   麦克风、摄像头、共享屏幕检测    /home/tz/Downloads/github/DankMaterialShell/quickshell/Services/PrivacyService.qml:14
  ──────────────────────────────  ────────────────────────────────────────────────────────────────────────────────────────────
   自定义 Matugen 配色             Theme.*、DankIcon、StyledText
  ──────────────────────────────  ────────────────────────────────────────────────────────────────────────────────────────────
   自建 Launcher/Clipboard         直接调用 DMS PopoutService

  这样可以删除 ActivSpot 中大部分定时轮询、临时文件 IPC 和外部脚本。

  ## 主要风险

  1. 与 DankBar 重叠

     ActivSpot 原本掌控整个顶部区域；插件无法自动让 DMS 中央栏腾位置。需要顶部偏移设置、隐藏中央栏内容，或者用 widget surface 占位。

  2. 通知重复

     如果灵动岛消费 DMS 通知，同时默认 notification popup 仍然启用，就会显示两次。需要提供“仅镜像通知”和“替代默认 popup”两种模式；后者可能需要很小的 DMS 核心接口扩展。

  3. 多显示器

  5. 许可证

     ActivSpot 是 GPLv3，而 DMS 主仓库是 MIT。若希望 DankIsland 保持 MIT，建议只参考交互和视觉概念，从头重写，避免直接复制 ActivSpot 的 QML 和脚本；否则需要单独评估并明确插件许可证。

  ## 推荐实施顺序

  - 第一步：最小技术原型，只验证 daemon 能否稳定创建顶部 PanelWindow
  - 第二步：实现时钟、媒体、音量和基础伸缩动画
  - 第三步：接入通知、天气、VPN、隐私状态和设置
  - 第四步：添加 CAVA、Discord、录屏和双气泡等高级功能