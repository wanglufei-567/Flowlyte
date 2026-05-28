## Flowlyte / 流境

<p align="center">
  <img src="media/app-icon.png" width="112" alt="Flowlyte app icon">
</p>

Flowlyte 是一款轻量的 macOS 白噪音播放器，用沉浸式音景、菜单栏快捷控制和休息计时，帮助你进入专注状态，也适合短休和放松

<p align="center">
  <img src="media/main-window.png" alt="Flowlyte main window">
</p>

### 功能

- 9 个内置音景：雨天、海浪、溪流、森林、雷雨、壁炉、风、风扇、咖啡馆
- 沉浸式主窗口：全窗口音景背景、中央播放控制、左右切换、底部音量和剩余时间
- 菜单栏快捷播放器：通过菜单栏弹窗播放、暂停、切换音景和调节音量
- 休息计时：支持 15、30、45、60 分钟，以及 5-180 分钟自定义时长
- 音景管理：可在设置面板中隐藏不常用音景，至少保留 1 个可见音景
- 语言切换：支持中文和 English，默认英文
- 离线使用：音频和背景图均随 App 本地打包，无运行时网络依赖
- 隐私优先：无账号、无分析、无跟踪、无网络请求

### 截图

#### 主窗口

![Flowlyte main window](media/main-window.png)

#### 设置面板

![Flowlyte settings panel](media/settings-panel.png)

#### 菜单栏播放器

<p>
  <img src="media/menu-bar-icon.png" width="36" alt="Flowlyte menu bar icon">
</p>

![Flowlyte menu bar popover](media/menu-popover.png)

### 下载与安装

Flowlyte 通过 GitHub Releases 发布

1. 打开项目的 Releases 页面
2. 下载最新版本的 `Flowlyte-版本号.dmg`
3. 打开 DMG，将 `Flowlyte.app` 拖入 `Applications`
4. 从 `Applications` 启动 Flowlyte

### macOS 安全提示

当前公开预览版没有使用 **Developer ID** 签名，也没有进行 Apple notarization，因此首次打开时 macOS 可能显示安全提示

如果你确认下载来源是本项目的 GitHub Release，可按 Apple 官方说明在 `System Settings > Privacy & Security` 中选择 `Open Anyway` 打开

参考：[Safely open apps on your Mac](https://support.apple.com/en-us/102445)

### 系统要求

- macOS 11 或更高版本
- Apple Silicon 或 Intel Mac

### 开发

打开 Xcode 工程：

```bash
open Flowlyte.xcodeproj
```

快速构建检查：

```bash
swift build
```

构建 Release App：

```bash
./tools/scripts/build_release.sh
```

创建 DMG：

```bash
./tools/scripts/create_dmg.sh 0.1.0
```

处理本地音频资源需要安装 `ffmpeg`：

```bash
python3 tools/scripts/process_audio_assets.py
```

### 技术栈

- SwiftUI：主窗口、设置面板、播放器界面
- AppKit：菜单栏状态项和 popover
- AVFoundation：本地循环音频播放
- UserDefaults：语言、音量、计时和可见音景设置持久化

### 许可证

Flowlyte 使用 MIT License 发布，详见 [LICENSE](LICENSE)
