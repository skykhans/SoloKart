# SoloKart

Godot 4.7.2 · GDScript · Windows x64 · 1.12.0

直接运行 `releases/1.12.0/windows/SoloKart.exe`，按 Enter 选择「单机试玩」。也可用 `SoloKart.exe -- --offline` 直接进入单机模式。无需账号、网络或 Node.js。首次可跳过引导，进入大厅后按 Enter 开赛。单机档案独立保存到 `user://practice_offline.cfg`，原试玩服务的 demo 数据保留在原目录，不自动导入。

联机请在启动页注册或登录，也可从单机大厅选择「联机登录」。每版均在 `releases/版本号/` 中提供当前用户安装包 `-win64-Setup.exe` 和免安装包 `-win64.zip`，任选一个。自建服务器还需要 `-accounts.zip`。详见[游玩说明](tools/游玩说明.txt)和[服务端部署](tools/服务端部署.md)。

1.7 加入稳态拖漂喷和专项训练。进阶与专家对手根据弯道规划氮气，部分车手争抢近路。

1.8 为三款赛车增加车身与轮毂细节，车手随转向倾身。六张赛道各有路面纹理、沿途景物和光照，最佳滑角的青色火花也会出现在回放里。

1.9 在大厅实时展示赛车和车手，选图时沿赛道飞行预览，发车前切换航拍和车手特写。比赛提供前后车秒差、可选滑角与连续喷射计数。结算可看个人统计和自动剪辑的精彩集锦。发动机随模拟转速变化，石板、木桥、冰面使用不同胎噪，最后一圈切换音乐编排。

1.10 重绘六条赛道和弯道内侧的近路，选图时从特色弯前开始飞行预览。大厅、车库、发车特写、跟车与回放镜头拉远，赛车碰撞范围不变。计时赛成绩、幽灵、排位赛道榜和联机录像按 `physics7` 与旧路线分开保存。

1.11 增加 26 处渐窄弯道。橙色路肩和小地图橙线标出收窄区，选图显示难度、窄弯数和最窄路宽。1.12 将赛车与车手统一缩至原尺寸的 62%，同步缩小车间碰撞与护栏接触范围。计时、幽灵、联机录像和排位赛道榜使用 `physics9`。

五种 AI 风格分别侧重抢内线、提前制动、双喷与近路、防守和冒险走线。进阶、专家及联机补位 AI 会记录本场每段用时、横向位置及碰撞代价，后续圈优先参考代价较低的走线。换场后清空记录。

退出时会等待云存档上传完成。本机设置不触发上传，云端刷新最佳成绩后只显示与成绩匹配的本地幽灵。重复进入同一方向的赛道可复用路面和路边景物，静止菜单按需重绘。

跟车镜头会提前看向弯道，喷射时平滑拉远。喷射时间条标出完美时机，漂移声随滑角和车速变化。标准和精细画质下，后轮会随车速和天气扬起水雾或雪粉。

## 本机联机

构建完成后，在项目根目录分别打开两个 PowerShell 窗口，使用同一 Windows 用户启动账号服务和对局服务。

```powershell
node ./tools/accounts.mjs
```

```powershell
./releases/1.12.0/windows/SoloKart.exe --headless -- --server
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
| `releases` | 分版本存放游戏程序、安装包、免安装压缩包和账号服务包 |

## Blender 美术工程

游戏运行时直接加载 GLB。使用 Blender 5.3 和 Godot 4.7 重建资源时，在项目根目录执行以下命令。`Workshop.blend` 是可编辑的组合展示工程，重建前请另存手改版本。

```powershell
blender -b --factory-startup --python-exit-code 1 -P tools/driver_costume.py
godot --headless --path . --script tools/build_characters.gd
blender -b --factory-startup --python-exit-code 1 -P tools/workshop.py -- releases/1.12.0-lingyun-preview/Workshop.blend
godot --headless --path . --import
```

只改赛车或场景时可在 Blender 编辑模式下修改原网格。保留对象名、`Pigment` 顶点色及 `Surface` UV。车身白色区域用于更换涂装，车辆 UV.x 小于 1 的区域编码材质类型，UV.y 区分金属。UV.x 的整数部分为 2、3 时分别映射 `assets/world/filigree.png` 的象牙羽纹与青玉云纹，下半幅用于生成车手的丝绸与发丝贴图。实时光照和换色由 Godot 着色器完成。使用以下命令从已编辑工程回导静态模型库，展示位置和重复实例会被排除。五位车手使用独立 GLB，服饰按骨骼局部坐标构建，修改后走上面的完整流程。

```powershell
blender -b releases/1.12.0-lingyun-preview/Workshop.blend --python-exit-code 1 -P tools/workshop.py
godot --headless --path . --import
```

## 局域网

先部署账号服务，确保对局服务能读取同一 `SOLOKART_ACCOUNTS` 目录。在服务器电脑的发行目录执行 `./SoloKart.exe --headless -- --server --bind=192.168.1.20`，将示例 IP 换成服务器的局域网地址。省略 `--bind` 仅监听本机。客户端在联机大厅输入同一地址。使用 UDP 29472，协议 SK110-1，适用于受信任的局域网。服务端与玩家端共用发行程序，服务端只启动网络与模拟。详细玩法、停止方法和档案位置见游玩说明。

服务端按 120 Hz 模拟，客户端每秒发送 60 次输入，服务器每秒发送 20 次状态。比赛由服务端裁定。回环测试覆盖 2、4、8 人，八车跑完一圈时按固定间隔跳过部分输入。实际跨机延迟、外网安全、长期并发容量还未验收。

## 本地构建

用 Godot 4.7.2 打开根目录的 `project.godot`。主场景为 `src/app/main.tscn`。物理频率为 120 Hz。联机统一使用“疾风”的标准驾驶参数。

安装 Godot 4.7.2 Windows x64 导出模板、Node.js 20+、Python 3 和 Inno Setup 6.7（ISCC.exe）。在项目根目录用 PowerShell 7 运行以下命令，`-Godot` 可指定控制台编辑器绝对路径。

```powershell
./tools/release.ps1 -Godot 'C:\Test\Godot_v4.7.2-stable_win64_console.exe' -Iscc 'C:\Program Files (x86)\Inno Setup 6\ISCC.exe'
```

发布脚本运行账号、存档、操控、物理、赛事流程、画面、角色骨骼、回放、联机和性能测试，生成许可文件与发行包，并检查客户端和对局服务端能否启动。流程测试使用 `.godot` 下的独立临时档案。`tests/rivals.gd` 在极光岭正反向检查五种驾驶风格的完赛差距、超车、喷射、近路、刹车与防守用道具。比赛测试采用固定随机种子，6 条赛道 × 4 种对战规则 × 3 档 AI，正反向各跑三圈。用 `python tools/render_windows.py <Godot图形版路径>` 在隔离桌面静音截图并采样 240 帧，追加 `--soak` 可进行 30 分钟轮换赛道测试。声音和实体手柄需实机验收。

玩家存档位于 `%APPDATA%\Godot\app_userdata\SoloKart`。账号服务默认将数据写入 `~/.solokart/accounts`。联机缓存按账号服务地址和账号分开。
