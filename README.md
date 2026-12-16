# SoloKart

Godot 4.7.2 · GDScript · Windows x64 网络客户端 · 1.6.0-rc3

本机单人试玩（Node.js 20+）双击根目录的 `试玩.cmd`，自动登录 `demo`，密码 `SoloKart123`。首次可选「跳过引导」，进入大厅后按 Enter 开赛。试玩服务仅监听 `127.0.0.1:29475`，随游戏退出，进度单独保存在 `~/.solokart/demo`。

运行 `dist/windows/SoloKart.exe`，注册或登录后进入游戏。单人和联机模式都需要账号。玩家只需下载 `-win64.zip`，自建服务器还需要 `-accounts.zip`。详见[游玩说明](docs/游玩说明.txt)和[服务端部署](docs/服务端部署.md)。

## 本机联机

构建完成后，在项目根目录分别打开两个 PowerShell 窗口，使用同一 Windows 用户启动账号服务和对局服务。

```powershell
node ./tools/accounts.mjs
```

```powershell
./dist/windows/SoloKart.exe --headless -- --server
```

启动客户端，保留默认账号服务地址 `http://127.0.0.1:29474`，注册并保存恢复码。进入「联机大厅」，连接 `127.0.0.1`，创建房间。第二个客户端用不同账号登录，输入六位房间码加入。所有玩家准备后开赛，也可设置 AI 补位。相同账号再次登录会使前一次登录失效。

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
| `src/data` | 档案、个人成绩、幽灵、联机录像、成就和杯赛进度 |
| `src/audio`、`src/visual` | 音效与几何生成 |
| `tests` | 无窗口流程测试和八车比赛矩阵 |
| `tools` | Windows 发布、账号服务与许可生成 |
| `docs` | [开发计划](docs/开发计划.md)和玩家说明 |

## 局域网

先部署账号服务，确保对局服务能读取同一 `SOLOKART_ACCOUNTS` 目录。在服务器电脑的发行目录执行 `./SoloKart.exe --headless -- --server --bind=192.168.1.20`，将示例 IP 换成服务器的局域网地址。省略 `--bind` 仅监听本机。客户端在联机大厅输入同一地址。使用 UDP 29472，协议 SK16-4，适用于受信任的局域网。服务端与玩家端共用发行程序，服务端只启动网络与模拟。详细玩法、停止方法和档案位置见游玩说明。

服务端按 120 Hz 模拟，客户端每秒发送 60 次输入，服务器每秒发送 20 次状态。比赛由服务端裁定。回环测试覆盖 2、4、8 人，八车跑完一圈时按固定间隔跳过部分输入。实际跨机延迟、外网安全、长期并发容量还未验收。

## 本地构建

用 Godot 4.7.2 打开根目录的 `project.godot`。主场景为 `src/app/main.tscn`。物理频率为 120 Hz。联机统一使用“疾风”的标准驾驶参数。

安装 Godot 4.7.2 Windows x64 导出模板、Node.js 20+ 和 Python 3。在项目根目录用 PowerShell 7 运行以下命令，`-Godot` 可指定控制台编辑器绝对路径。

```powershell
./tools/release.ps1
```

发布脚本运行账号、存档、操控、物理、赛事流程、画面、角色骨骼、回放、联机和性能测试，生成许可文件与发行包，并检查客户端和对局服务端能否启动。流程测试使用 `.godot` 下的独立临时档案。比赛测试采用固定随机种子，6 条赛道 × 4 种对战规则 × 3 档 AI，各跑三圈。用 `python tools/render_windows.py <Godot图形版路径>` 在隔离桌面静音截图并采样 240 帧，追加 `--soak` 可进行 30 分钟轮换赛道测试。声音和实体手柄需实机验收。

玩家存档位于 `%APPDATA%\Godot\app_userdata\SoloKart`。账号服务默认将数据写入 `~/.solokart/accounts`。本地缓存按账号服务地址和账号分开。
