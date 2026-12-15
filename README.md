# SoloKart

Godot 4.7.2 · GDScript · Windows x64 · 1.2.0-rc11 离线与局域网候选版

运行 `dist/windows/SoloKart.exe`，按 Enter 快速开赛。分发使用 `dist/SoloKart-1.2.0-rc11-win64.zip`，包含程序、[游玩说明](docs/游玩说明.txt)和第三方许可。项目从源代码检出时需要先执行发布脚本生成 `dist`。

## 项目结构

| 位置 | 职责 |
| --- | --- |
| `assets/ui`、`assets/world` | 修仙主题主视觉、玉印图集与云海全景 |
| `assets/branding` | 原创标志、图标与启动图。发布时由两份 SVG 生成 ICO 和 PNG |
| `src/app` | 主场景、菜单导航、输入、比赛生命周期和镜头 |
| `src/race` | 参赛者、AI、碰撞、计圈、排名、道具和组队裁定 |
| `src/net` | ENet 通信、联机界面、房间、权威模拟、赛季和社交档案 |
| `src/kart` | 车辆运动模型与车辆外观 |
| `src/track` | 赛道曲线、地形资源、路面、场景和赛场物体管理 |
| `src/ui` | 菜单、比赛信息、地图和结算展示 |
| `src/data` | 档案、个人成绩、幽灵、成就和杯赛进度 |
| `src/audio`、`src/visual` | 音效与几何生成 |
| `tests` | 无窗口流程测试和八车比赛矩阵 |
| `tools` | Windows 发布与许可生成 |
| `docs` | [开发计划](docs/开发计划.md)和玩家说明 |

## 局域网

在服务器电脑的发行目录执行 `./SoloKart.exe --headless -- --server --bind=192.168.1.20`，将示例 IP 换成服务器的局域网地址。省略 `--bind` 仅监听本机。客户端在联机大厅输入同一地址。使用 UDP 29472，协议 SK12-7，适用于受信任的局域网。服务端与玩家端共用发行程序，服务端只启动网络与模拟。详细玩法、停止方法和档案位置见游玩说明。

服务端按 120 Hz 模拟，客户端每秒发送 60 次输入，服务器每秒发送 20 次状态。比赛由服务端裁定。回环测试覆盖 2、4、8 人，八车跑完一圈时按固定间隔跳过部分输入。实际跨机延迟、外网安全、长期并发容量还未验收。

## 本地构建

用 Godot 4.7.2 打开根目录的 `project.godot`。主场景为 `src/app/main.tscn`。物理频率为 120 Hz。默认车型“疾风”延续原型的操控参数。

安装 Python 3 和 4.7.2 Windows x64 导出模板后，在项目根目录用 PowerShell 7 执行以下命令。也可通过 `-Godot` 指定控制台版编辑器的绝对路径。脚本将正式版模板缓存至 `.godot/windows_release_x86_64.exe`。

```powershell
./tools/release.ps1
```

发布过程以 `--headless` 运行 `tests/controls.gd`、`tests/latency.gd`、`tests/physics.gd`、`tests/flow.gd`、`tests/academy.gd`、`tests/visual.gd`、`tests/online.gd`、`tests/lobby.gd`、`tests/performance.gd`、`tests/grid.gd`、许可生成、Release 导出和 EXE 启动检查。流程测试使用 `.godot` 下的独立临时档案。矩阵测试采用固定随机种子，3 条赛道 × 4 种对战规则 × 3 档 AI，各跑三圈。用 `python tools/render_windows.py <Godot图形版路径>` 在隔离桌面静音截图并采样 240 帧，追加 `--soak` 可进行 30 分钟轮换赛道测试。声音和实体手柄需实机验收。

玩家存档位于 `%APPDATA%\Godot\app_userdata\SoloKart`。没有新档案时读取原型的调校、静音和风车谷三圈最佳时间，下一次保存写入新目录。
