# Quiddre Flash（原生版）

iOS 与 Samsung 设备识别工具，Windows 原生实现。和 Python 版功能一致，但控件层换成 Win32 + Direct2D 自绘，产物是 **335 KB** 的单文件 exe：不依赖运行时、不依赖任何 DLL、不释放临时目录、冷启动 0.3 秒内出窗口。

## 为什么单开一个原生版

Python + PySide6 那版压到 24.7 MB 已经是 Qt 的下限，而且 PyInstaller 单文件每次启动都要解包到临时目录。原生版把这两件事一起解决：

- 体积 24.7 MB → 335 KB
- 启动从 2–4 秒降到 0.3 秒，无临时目录解包
- 依赖只剩系统自带的 d2d1.dll / dwrite.dll / setupapi.dll
- 静态编译、无壳、无自解压，杀软误报面小

## 技术构成

- 界面：Win32 窗口 + Direct2D 绘制 + DirectWrite 文字。所有控件自绘：圆角卡片、模式 pill、平台徽章、按钮、滚动列表，没有一张位图贴图
- 平台徽章：几何矢量，Apple 是带刘海的圆角机身，Samsung 是带居中打孔的圆角机身，随 DPI 缩放
- 应用图标：唯一的外部资源，编进 PE 资源段（多尺寸 ico）
- 识别：`SetupDiGetClassDevsW(NULL, "USB", NULL, DIGCF_PRESENT | DIGCF_ALLCLASSES)` 遍历 USB 枚举器，读 `SPDRP_DEVICEDESC` / `SPDRP_FRIENDLYNAME` / `SPDRP_LOCATION_INFORMATION`，从实例 ID 解 VID / PID / 序列号，`&MI_xx` 子接口归并回父设备
- 模式判定：先用内置 PID 表，未命中退回描述关键字（DFU / Recovery / Download / MTP）
- 轮询：`SetTimer` 1.5 秒一次，生成设备签名，变了才重绘
- CRT：静态链接 `/MT`，加 `/GL /LTCG /OPT:REF /OPT:ICF`

## 功能

- 实时监听插拔与模式切换，列表自动刷新
- Apple：正常模式、恢复模式、DFU 模式
- Samsung：正常模式、Download（Odin）模式、Recovery 模式
- 每台设备卡片：机型名、序列号、模式 pill
- 详情面板：基本信息、连接信息（VID/PID、端口位置）、当前可执行操作
- 空态引导、状态栏原因提示、重新扫描按钮、滚轮滚动、高 DPI 适配、深色标题栏

## 构建

需要 Visual Studio 2022 Build Tools，勾选 MSVC v143 x64 生成工具与 Windows 11 SDK（`d2d1.lib`、`dwrite.lib` 来自 SDK）。

```powershell
pwsh -File build.ps1
```

脚本默认在 `D:\VSBuildTools\VC\Auxiliary\Build\vcvars64.bat` 找编译环境，换机器改 `$VcVars` 即可。产物 `dist\QuiddreFlash.exe`。

仓库只收源码，不收二进制。`res/app.ico` 缺失时，`build.ps1` 会调 `tools/make_icon.py`（Pillow，按 `src/ui.cpp` 里同一套几何重绘 Q 环与折线尾），生成多尺寸 ico 后再编译。

## 目录

```
src/
  main.cpp      入口、窗口过程、定时器、DPI
  ui.cpp        全部绘制与命中测试（Direct2D / DirectWrite）
  ui.h          绘制层对外接口
  device.cpp    SetupAPI 枚举、VID/PID 分类、模式判定
  device.h      设备数据结构
  theme.h       配色与尺寸（DIP）
res/
  app.rc        图标资源
  app.ico       多尺寸图标（本地生成，不入库）
tools/
  make_icon.py  按 UI 同源几何重绘图标
build.ps1       编译脚本（静态链接、LTCG、大小优化）
```

## 与 Python 版的关系

两版并存、互不覆盖：Python 版在 `QuiddreFlash` 目录（24.7 MB），原生版在 `QuiddreFlashCpp` 目录（335 KB）。原生版是主推版本，Python 版留作参照与功能试验田。

## 已知限制

- 未做代码签名，首次运行有 SmartScreen 提示
- 只覆盖 USB 有线连接
- 1.0 只识别，不含刷机、备份、文件传输

## 许可

本项目采用 MIT 许可，全文见 [LICENSE](LICENSE)。可自由使用、修改、商用与闭源分发，只需保留版权与许可声明；作者不对使用后果承担责任。

运行时只调用系统自带的 d2d1.dll / dwrite.dll / setupapi.dll，不链接任何第三方库；构建期用到的 Pillow（仅用于生成 ico）遵循 HPND 许可。
