# FuckKook

# 构建（CMake）

## 环境要求

- Visual Studio 2022（安装“使用 C++ 的桌面开发”工作负载，含 MSVC v143 与 MASM）
- CMake 3.20+
- vcpkg（用于安装 Detours，清单见 `vcpkg.json`）

## 构建命令

设置 `VCPKG_ROOT` 环境变量指向 vcpkg 根目录后，CMake 会自动加载 vcpkg toolchain（也可在命令行显式传入 `-DCMAKE_TOOLCHAIN_FILE=...`）：

```powershell
# x64（默认）
$env:VCPKG_ROOT = "C:\path\to\vcpkg"
cmake --preset default
cmake --build --preset release-x64

# Win32 / x86
cmake --preset x86
cmake --build --preset release-x86
```

生成的文件：

- DLL（代理 `version.dll`）：`build/Release/version.dll`（x86 在 `build-x86/Release/version.dll`）
- 启动器：`build/Release/StartKOOK.exe`（静态 CRT，单个 exe 即可分发）

`UserFiles/payload.js` 修改后会在构建时自动重新生成 `kookclean_payload.h`（位于各自构建目录的 `generated/` 下，不改动源码目录）。
也可以用 Visual Studio 2022 直接“打开本地文件夹”加载本项目的 CMake 工程（vcpkg toolchain 文件路径需通过 `-DCMAKE_TOOLCHAIN_FILE` 或 `VCPKG_ROOT` 指定，不要写死在某台机器的配置里）。

## 可复现构建说明

- Detours 版本由 `vcpkg.json` + `vcpkg-configuration.json` 中的 `baseline` 提交哈希锁定，不会因上游发布新版而变化。
- 编译与链接启用了 `/Brepro` 和 `/PDBALTPATH:%_PDB%`，PE 时间戳与 PDB 路径信息已做确定性处理。
- 在相同的 MSVC 编译器版本（如 VS 2022 17.9）和 Windows SDK 版本下，不同机器、不同磁盘目录构建出的 Release 二进制文件哈希一致。

打包给启动器使用时，目录结构应为（也可直接运行 `tools/package-release.ps1 -BuildDir build` 自动生成 zip 和 SHA-256 校验文件）：

```text
KOOK 根目录（含 KOOK.exe）/
├─ StartKOOK.exe
└─ KookClean/
   ├─ version.dll
   └─ kook-adblock.txt
```

# CI / CD（GitHub Actions）

仓库内置两条流水线（位于 `.github/workflows/`）：

- **Build（CI）**：推送到 `master` 或 `dev/**`、向 `master` 发起 PR 时自动运行，在 `windows-2022` 上编译 `Release x64`、`Release x86`、`Debug x64`。其中 Release 包会作为 Actions Artifact 上传（保留 14 天），可直接下载测试。
- **Release（CD）**：
  - 推送以 `v` 开头的标签（如 `git tag v1.0.0 && git push origin v1.0.0`），会自动构建 x64 / x86 发布包并创建 GitHub Release，附带 zip 压缩包及 `.sha256` 校验文件。
  - 也可在 GitHub 的 Actions 页面手动运行 `Release`：输入标签名会创建 Release；标签留空则只构建测试包，不发布。

CI 使用 GitHub Runner 预装的 vcpkg（读取 `VCPKG_ROOT` / `VCPKG_INSTALLATION_ROOT` 环境变量，不写死路径），依赖版本同样由仓库中的 `vcpkg-configuration.json` baseline 锁定。

# 用法
将内容解压到你的kook根目录，不是app-xxxx里面，就是外面的根目录

每次启动要从“启动KOOK.exe”否则每次更新后需要手动安装，改一下自己的启动快捷方式习惯就行了

KookClean文件夹里面有个叫“kook-adblock.txt”

这个是广告匹配器，里面有教你如何匹配新广告，如果不会可以等更新或者提交Issues，也欢迎提交PR，欸嘿嘿

你可以点击软件左上角进入调试模式来定位广告或者其他元素，如果没有加载DLL，也可以用键盘Ctrl+Shift+Alt+0来唤起调试界面

不仅去除广告，并且阻止了KOOK进入主播模式，允许在 OBS 或 B站直播姬 运行的情况下使用Kook语音聊天

# 已实现功能

## 防检测 | 防主播模式 | 防手机号验证（其他应用可提Issues，带进程名）

收录【OBS】【B站直播姬】

## 去除广告 | 自定义元素屏蔽（支持自定义，见kook-adblock.txt）

## 前端Dev调试模式（原生）

## 进程伪造 | 状态伪造（伪造显示你正在玩XXX，或者正在听歌XXX）

# 鸣谢：

Fork仓库自https://github.com/SakuraKoi/FuckKookObs

遵循并同为GPL-3.0开源协议

# LLM提醒

项目由GPT-6 Astra和DeepSeek参与协助项目，（仅修改部分）AI占比95%
