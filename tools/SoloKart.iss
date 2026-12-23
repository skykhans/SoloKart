[Setup]
AppId=SoloKart
AppName=SoloKart
AppVersion={#GameVersion}
VersionInfoVersion={#GameVersion}.0
DefaultDirName={localappdata}\Programs\SoloKart
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
DisableProgramGroupPage=yes
OutputDir=..\releases\{#GameVersion}
OutputBaseFilename=SoloKart-{#GameVersion}-win64-Setup
SetupIconFile=..\assets\branding\icon.ico
UninstallDisplayIcon={app}\SoloKart.exe
WizardStyle=modern
Compression=lzma2/fast
SolidCompression=yes
CloseApplications=no

[Tasks]
Name: "desktopicon"; Description: "创建桌面快捷方式"; Flags: unchecked

[Files]
Source: "..\releases\{#GameVersion}\windows\SoloKart.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\releases\{#GameVersion}\windows\游玩说明.txt"; DestDir: "{app}"
Source: "..\releases\{#GameVersion}\windows\第三方许可.txt"; DestDir: "{app}"

[Icons]
Name: "{userprograms}\SoloKart"; Filename: "{app}\SoloKart.exe"
Name: "{userdesktop}\SoloKart"; Filename: "{app}\SoloKart.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\SoloKart.exe"; Description: "启动 SoloKart"; Flags: nowait postinstall skipifsilent

[Messages]
SetupAppTitle=安装程序
SetupWindowTitle=安装 %1
ButtonBack=上一步(&B)
ButtonNext=下一步(&N)
ButtonInstall=安装(&I)
ButtonCancel=取消
ButtonOK=确定
ButtonFinish=完成(&F)
ButtonWizardBrowse=浏览(&R)...
ButtonNewFolder=新建文件夹(&M)
BrowseDialogTitle=浏览文件夹
BrowseDialogLabel=请选择安装目录，点击「确定」。
WizardSelectDir=选择安装位置
SelectDirDesc=要将 [name] 安装到哪里？
SelectDirLabel3=[name] 将安装到以下文件夹。
SelectDirBrowseLabel=点击「下一步」继续，或点击「浏览」更换目录。
DiskSpaceGBLabel=至少需要 [gb] GB 可用空间。
DiskSpaceMBLabel=至少需要 [mb] MB 可用空间。
DirExistsTitle=文件夹已存在
DirExists=文件夹 %1 已存在。是否继续安装到此目录？
WizardSelectTasks=快捷方式
SelectTasksDesc=选择快捷方式的位置
SelectTasksLabel2=你可以从开始菜单启动 [name]，也可以选择在桌面创建快捷方式。
WizardReady=准备安装
ReadyLabel1=已准备好安装 [name]。
ReadyLabel2a=点击「安装」开始，或点击「上一步」修改选项。
ReadyLabel2b=点击「安装」开始。
ReadyMemoDir=安装位置
ReadyMemoTasks=附加选项
WizardPreparing=正在准备安装
WizardInstalling=正在安装
InstallingLabel=正在安装 [name]，请稍候。
StatusCreateDirs=正在创建目录…
StatusExtractFiles=正在解压文件…
StatusCreateIcons=正在创建快捷方式…
StatusSavingUninstall=正在保存卸载信息…
StatusRunProgram=正在完成安装…
FinishedHeadingLabel=[name] 安装完成
FinishedLabel=从开始菜单启动 [name]。在游戏首页按 Enter 即可单机试玩。
ClickFinish=点击「完成」退出安装程序。
UninstallAppTitle=卸载程序
UninstallAppFullTitle=卸载 %1
ConfirmUninstall=确定卸载 %1 吗？本机玩家存档将保留。
WizardUninstalling=正在卸载
UninstallStatusLabel=正在移除 %1，请稍候。
StatusUninstalling=正在卸载 %1…
UninstalledAll=已卸载 %1。
