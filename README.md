# SoloKart

Godot 4.7.2 · GDScript · Windows x64 / Web · 1.5.0-rc2

运行 `dist/windows/SoloKart.exe`，按 Enter 快速开赛。源代码检出后先按下方说明构建。分发包位于 `dist`，文件名分别以 `-win64.zip` 和 `-web.zip` 结尾。详见[游玩说明](docs/游玩说明.txt)和[网站部署](docs/网站部署.md)。

## 本机跨端联机

构建双端后，在项目根目录用 Node.js 20 或更高版本运行 `node tools/preview-web.mjs`。预览仅监听本机，按 Ctrl+C 同时停止网站和游戏服务。

1. 桌面浏览器打开 `http://127.0.0.1:8080/`，进入「联机大厅」自动连接，选择「创建房间」。
2. 运行 Windows 客户端，进入「联机大厅」，输入 `ws://127.0.0.1:8080/ws` 后连接，填写六位房间码，选择「加入房间」。
3. 两边都选「准备」。浏览器和 Windows 分别生成车手密钥，清除网站数据会失去该浏览器的身份和本地进度。

## 项目结构

| 位置 | 职责 |
| --- | --- |
| `assets/ui`、`assets/world` | 修仙主题主视觉、玉印图集与云海全景 |
| `assets/branding` | 原创标志、图标与启动图。发布时由两份 SVG 生成 ICO 和 PNG |
| `src/app` | 主场景、菜单导航、输入、比赛生命周期和镜头 |
| `src/race` | 参赛者、AI、碰撞、计圈、排名、道具和组队裁定 |
| `src/net` | WebSocket 和 ENet 通信、联机界面、房间、权威模拟、赛季和社交档案 |
| `src/kart` | 车辆运动模型与车辆外观 |
| `src/track` | 赛道曲线、地形资源、路面、场景和赛场物体管理 |
| `src/ui` | 菜单、比赛信息、地图和结算展示 |
| `src/data` | 档案、个人成绩、幽灵、成就和杯赛进度 |
| `src/audio`、`src/visual` | 音效与几何生成 |
| `tests` | 无窗口流程测试和八车比赛矩阵 |
| `tools` | 双端发布、网页预览与许可生成 |
| `docs` | [开发计划](docs/开发计划.md)和玩家说明 |

## 局域网

在服务器电脑的发行目录执行 `./SoloKart.exe --headless -- --server --bind=192.168.1.20`，将示例 IP 换成服务器的局域网地址。省略 `--bind` 仅监听本机。客户端在联机大厅输入同一地址。使用 UDP 29472，协议 SK13-1，适用于受信任的局域网。服务端与玩家端共用发行程序，服务端只启动网络与模拟。详细玩法、停止方法和档案位置见游玩说明。

服务端按 120 Hz 模拟，客户端每秒发送 60 次输入，服务器每秒发送 20 次状态。比赛由服务端裁定。回环测试覆盖 2、4、8 人，八车跑完一圈时按固定间隔跳过部分输入。实际跨机延迟、外网安全、长期并发容量还未验收。

## 本地构建

用 Godot 4.7.2 打开根目录的 `project.godot`。主场景为 `src/app/main.tscn`。物理频率为 120 Hz。默认车型“疾风”延续原型的操控参数。

在 Godot 中安装 4.7.2 对应平台的导出模板，Windows 打包还需要 Python 3。脚本将正式版模板缓存至 `.godot`，Web 使用单线程 `web_nothreads_release.zip`。在项目根目录用 PowerShell 7 执行以下命令，`-Godot` 可指定控制台编辑器绝对路径。

```powershell
./tools/release.ps1 -Target All
```

省略 `-Target` 只发布 Windows，`-Target Web` 只发布网页。`tests/lobby.gd` 分别通过 ENet 和 WebSocket 测试房间、准备、比赛、重连和结算。Web 发布还会使用导出的 `index.pck` 启动一次无窗口服务端。

发布过程以 `--headless` 运行 `tests/controls.gd`、`tests/latency.gd`、`tests/physics.gd`、`tests/flow.gd`、`tests/academy.gd`、`tests/visual.gd`、`tests/online.gd`、`tests/lobby.gd`、`tests/performance.gd`、`tests/grid.gd`、许可生成、Release 导出和 EXE 启动检查。流程测试使用 `.godot` 下的独立临时档案。矩阵测试采用固定随机种子，6 条赛道 × 4 种对战规则 × 3 档 AI，各跑三圈。用 `python tools/render_windows.py <Godot图形版路径>` 在隔离桌面静音截图并采样 240 帧，追加 `--soak` 可进行 30 分钟轮换赛道测试。声音和实体手柄需实机验收。

玩家存档位于 `%APPDATA%\Godot\app_userdata\SoloKart`。没有新档案时读取原型的调校、静音和风车谷三圈最佳时间，下一次保存写入新目录。
