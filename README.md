# SoloKart

Godot 4.7.2 · GDScript · Windows x64 · 0.4.0 离线版

运行 `dist/windows/SoloKart.exe`，按 Enter 快速开赛。分发使用 `dist/SoloKart-0.4.0-win64.zip`，包含程序、[游玩说明](docs/游玩说明.txt)和第三方许可。项目从源代码检出时需要先执行发布脚本生成 `dist`。

## 项目结构

| 位置 | 职责 |
| --- | --- |
| `src/app` | 主场景、菜单导航、输入、比赛生命周期和镜头 |
| `src/race` | 参赛者、AI、碰撞、计圈、排名、道具和组队裁定 |
| `src/kart` | 车辆运动模型与车辆外观 |
| `src/track` | 赛道曲线、路面、场景和赛场物体管理 |
| `src/ui` | 菜单、比赛信息、地图和结算展示 |
| `src/data` | 档案、个人成绩、幽灵、成就和杯赛进度 |
| `src/audio`、`src/visual` | 音效与几何生成 |
| `tests` | 无窗口流程测试和八车比赛矩阵 |
| `tools` | Windows 发布与许可生成 |
| `docs` | [开发计划](docs/开发计划.md)和玩家说明 |

## 本地构建

用 Godot 4.7.2 打开根目录的 `project.godot`。主场景为 `src/app/main.tscn`。物理频率为 120 Hz。默认车型“疾风”延续原型的操控参数。

安装 4.7.2 Windows x64 导出模板后，在项目根目录用 PowerShell 7 执行以下命令。也可通过 `-Godot` 指定控制台版编辑器的绝对路径。脚本将正式版模板缓存至 `.godot/windows_release_x86_64.exe`。

```powershell
./tools/release.ps1
```

发布过程以 `--headless` 运行 `tests/flow.gd`、`tests/grid.gd`、许可生成、Release 导出和 EXE 启动检查。流程测试使用 `.godot` 下的独立临时档案。矩阵测试采用固定随机种子，3 条赛道 × 4 种对战规则 × 3 档 AI，各跑一圈。图形、声音、实体手柄和长时间性能需要单独验收。

玩家存档位于 `%APPDATA%\Godot\app_userdata\SoloKart`。没有新档案时读取原型的调校、静音和风车谷三圈最佳时间，下一次保存写入新目录。
