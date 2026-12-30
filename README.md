# 夏至 · Summer

夏至（Summer）是一款基于 Flutter 的 AI 陪伴应用：把 **Live2D 角色、角色聊天、语音合成与口型、工具调用、主动联系、日程/笔记、白噪音与机器人控制** 放在同一个本地应用中。

> 当前版本：`1.4.0` · 主要面向 Android 真机验证。仓库保留了 Flutter 的其他平台目录，但不同平台对 Live2D、通知、蓝牙等原生能力的支持程度可能不同。

仓库地址：<https://github.com/HeYanyee/summer>

---

## 功能特性

### 陪伴页与 Live2D

- 陪伴页常驻 Live2D 角色，支持拖动、双指缩放和显示/隐藏；
- 最近对话托盘与角色聊天页共享同一段会话历史，支持回复实时流式显示；
- 展开对话托盘时会重新读取绑定角色卡、会话和消息，自动滚动到最新消息；
- 支持图片/视频陪伴壁纸、白噪音/环境音/纯音乐面板；
- Live2D 触摸区域采用归一化多边形坐标：
  - 大区域：头、上半身、右手臂、左手臂；
  - 头部细分：眼睛、脸颊、鼻子、嘴、耳朵；
  - 上半身细分：脖子、胸口、胸部、肚子；
  - 只在同一细分区域内点击/滑动时使用细分文案；跨细分区域会退化为「头」或「上半身」；离开大区域则本次触摸无效。

### AI 对话与工具

- 角色卡、角色聊天、会话管理；
- 支持 DeepSeek 与豆包系列模型（通过各自的 API 配置）；
- 流式回复、角色人设、上下文轮数等会话设置；
- 角色聊天页和陪伴页都支持真实的工具调用循环（`tool_calls`）：
  - 当前时间、计算器、位置、天气；
  - 笔记、日程；
  - 提醒/定时消息（`set_timer`）；
  - DeepSeek 网页搜索与网页抓取（`web_search` / `web_fetch`）。
- 网页搜索/抓取在 **工具 → API配置 → 网页工具 API 配置** 中使用单独的 DeepSeek API Key，不会复用聊天或 TTS 的 Key。

### 语音与口型

- 支持 MiniMax 与豆包 TTS；
- 普通对话回复与主动消息都支持自动朗读；
- 可选实时元音口型（基于 MFCC 和元音模板）：
  - 在 **工具 → TTS 配置 → 元音口型校准** 中校准当前音色；
  - 模板按「提供商 + 模型 + 音色」分别缓存，切换音色后自动失效；
  - 没有校准模板时仍可普通朗读，并回退到 Live2D Talk 口型动作。
- 自动朗读跟随角色卡的「自动朗读AI回复」开关；主动消息在 App 可见（含浮窗/多窗口失焦）时也会自动朗读。

### 主动联系（真人感）

- 在 **陪伴设置 → 每日主动联系** 中开启：
  - 每天随机 `x` 个时间点（`x ≤ 5`）触发 AI 决策；
  - 可触发时间为 `00:00～24:00`；
  - 错过的已排期时间点会在下次启动/恢复时补发，并有确定性消息 ID 防止重复补发；
- 当用户持续停留在陪伴页且没有切换 Tab/页面时：
  - 超过 5 分钟后进入空闲触发循环，每随机 5～10 分钟触发一次 AI 决策；
  - 离开陪伴页、切到后台、发送消息或 AI 正在生成回复时暂停并重新计时；
  - App 可见但失焦（如手机浮窗/小窗，对应 `inactive`）时不会中断挂机计时；
- 每次主动机会由 AI 结合最近对话、当前时间、当天已发送数量等决定是否发送；
  - 开启工具时，AI 可以先调用搜索、天气等工具，再输出 JSON 决定是否发送；
  - 采用临时上下文，决策提示和工具调用过程不会污染真实聊天记录；
  - 发送成功后写入陪伴绑定的共享会话，并支持自动朗读；
  - 应用完全在后台时不会自动朗读，可依靠通知得知有新消息；
- 调试日志：**陪伴设置 → 主动联系 → 查看调试日志**，可查看计时开始/取消、随机等待时长、AI 决策结果与工具调用记录。

### 工具与机器人

- 笔记管理、日程、定时器管理；
- 角色卡配置、API 配置、TTS 配置、陪伴壁纸设置；
- 本地人脸管理/识别（离线人脸检测）；
- SummerRobot 机器人：BLE 连接、相机画面、移动/转向/传感器命令，协议见 [docs/robot_command_protocol.md](docs/robot_command_protocol.md)。

---

## 运行环境

- Flutter **3.44.x**（当前开发环境为 3.44.9）
- Dart SDK `^3.11.5`（见 `pubspec.yaml`）
- Android SDK / Java 17；日常开发与真机测试主要为 Android
- Windows 桌面运行时需要较新的 **Microsoft Visual C++ 2015-2022 Redistributable (x64)**。
  若启动时出现 `0xC0000005 (ACCESS_VIOLATION)` 且指向 `MSVCP140.dll`，请安装最新版运行库，
  或把 Visual Studio 的 `Microsoft.VC143.CRT` 下的 DLL 放到构建产物 EXE 同目录。

---

## 快速开始

```powershell
git clone https://github.com/HeYanyee/summer.git
cd summer
flutter pub get
flutter run -d <device-id>
```

项目内含本地 Flutter 插件 `packages/flutter_live2d`，无需单独从远程拉取。

构建安装包：

```powershell
# 调试包
flutter build apk --debug

# 通用 release 包
flutter build apk --release

# 按 CPU 架构拆分（建议发布到真机时使用）
flutter build apk --release --split-per-abi
```

APK 默认输出目录：

```text
build/app/outputs/flutter-apk/
```

> 安装包体积说明：当前 `assets/sounds` 约 134 MB，再加上字体和多 ABI 原生库，通用 release 包约 280 MB、debug 包约 410 MB。正式分发建议使用 `--split-per-abi` 或 Android App Bundle，并在需要时压缩音频资源。

---

## 使用前配置

1. **聊天 API**
   - 打开 **工具 → API配置**，添加聊天配置并填入 API Key；
   - 在会话设置中选择对应模型/API 配置；
   - 支持 DeepSeek 与豆包模型，模型提供方需要能访问对应 API。

2. **TTS**
   - 打开 **工具 → TTS 配置**，选择 MiniMax 或豆包 TTS 提供商，填写 API Key、模型和音色并启用；
   - 在 **元音口型校准** 中点击「校准当前音色」可合成并缓存当前音色的 5 个元音模板；
   - 拥有模板后，陪伴页的自动朗读会使用实时元音口型；没有模板也能正常朗读。

3. **网页搜索/抓取**
   - 打开 **工具 → API配置 → 网页工具 API 配置**，填写独立的 DeepSeek API Key；
   - 角色聊天中打开角色卡的「启用工具」后，AI 可以调用 `web_search`/`web_fetch`；
   - 陪伴页执行工具调用时复用同一会话的工具开关。

4. **陪伴角色与主动消息**
   - 在 **陪伴设置** 中绑定一个角色卡；
   - 在角色卡设置里按需开启「启用工具」和「自动朗读AI回复」；
   - 在陪伴设置里打开「每日主动联系」开关，可调节每天随机时间点数量（1～5）。

> 所有 API Key 都保存在设备本地数据库，请不要把包含密钥的导出文件、日志或数据库提交到公开仓库。第三方 API/TTS/工具服务可能产生费用，请留意各自计费规则。

---

## 目录结构

```text
lib/
├── main.dart                         应用入口与全局初始化
├── chat/                             消息处理、工具调用循环、版本与特殊命令
├── models/                           Isar 数据模型（角色、会话、消息、笔记、日程等）
├── screens/
│   ├── home/                         陪伴页、Live2D、聊天条、主动消息设置
│   ├── characters/                   角色卡与角色聊天
│   ├── conversation/                 会话列表与普通聊天
│   └── tools/                        API/TTS/角色/日程/笔记/机器人/壁纸等工具页
├── services/
│   ├── api_service.dart              聊天 API、流式响应、工具调用解析
│   ├── storage_service.dart          Isar 本地存储
│   ├── web_tool_service.dart         DeepSeek 网页搜索/抓取
│   ├── proactive_*.dart              每日随机/挂机空闲主动联系
│   ├── timer_service.dart            定时消息与系统通知
│   ├── voice_service.dart            TTS、音频播放与口型
│   ├── lip_sync/                     MFCC、元音校准与口型映射
│   └── robot_command_service.dart    SummerRobot BLE 通信
├── tools/                            预定义工具与处理器
└── utils/                            常量、主题等

docs/robot_command_protocol.md        手机 ↔ SummerRobot 通信协议
packages/flutter_live2d/              本地 Live2D Flutter 插件
assets/                               Live2D 模型、音频、字体、图片
test/                                 单元测试
```

---

## 测试与静态检查

```powershell
flutter analyze --no-pub

flutter test test/lip_sync_test.dart
flutter test test/live2d_touch_regions_test.dart
```

当前主要测试覆盖：

- TTS 元音模板/口型合成与播放映射的基础逻辑；
- Live2D 头部与上半身层级触摸区域、跨细分区域退化和跨大区域失效。

---

## 数据与隐私

- 聊天记录、角色卡、API 配置、笔记、日程、提醒等主要存储在设备本地 Isar 数据库；
- 定时消息和主动联系计划还使用文档目录中的 JSON 状态文件；
- API 请求会发送到用户配置的模型/TTS/工具提供商；机器人通过 BLE 与本机硬件通信；
- 请勿提交 `.env`、API Key、数据库、日志或其他个人数据。仓库已忽略 `.dart_tool/`、`build/`、`*.log` 等生成/临时目录。

## License

本项目采用 [MIT License](LICENSE) 开源。

Copyright (c) 2026 HeYanyee
