# Stardew Valley — macOS arm64 patcher (no Rosetta needed)

[中文](#中文说明) | [English summary](#english-summary) | [AI / agent guide](AI_README.md)

---

## 中文说明

让 **x86_64-only** 的《星露谷物语》(Stardew Valley) 1.6.15 macOS 版在 **没有 Rosetta 2 的 arm64 Mac** 上运行（例如虚拟化的 arm64 macOS）。

适用症状：启动即退出，终端运行报：

```
./Stardew Valley: Bad CPU type in executable
```

### 原理

星露谷的 Mac 版是自包含的 .NET 6 应用：游戏逻辑 DLL 是架构无关的 IL，只有 .NET 运行时和少数原生库是 x86_64。本脚本把它们替换为 arm64 版本，让 .NET 在 arm64 上直接 JIT 运行 IL，完全不经过 Rosetta：

1. 备份原版 App 到 `Stardew Valley.app.orig`
2. 下载并替换 **.NET 6.0.32 osx-arm64 运行时**（微软官方包，校验 SHA-256）
3. 下载 arm64 apphost 模板并写入绑定名 `Stardew Valley.dll`，替换原 x64 主程序
4. 把 6 个含 x64 ReadyToRun 原生码的托管 DLL 的 PE Machine 头 `0x8664` 改成 `0xAA64`（ARM64），让 CLR 跳过 x64 R2R、改用 IL
5. 换上开源 arm64 原生库：SDL2 2.32.10（通用）、SkiaSharp native（Skia m88，通用）、OpenAL Soft 1.25.2（arm64）
6. 删除 x86-only 的 `libFAudio.0.dylib`、`libGalaxy64.dylib`、`libGalaxyCSharpGlue.dylib`（GOG Galaxy 联机/成就组件，单机不需要）
7. 重新 ad-hoc 签名

> 本仓库**不包含任何游戏文件**。你需要自己拥有正版游戏。

### 用法

要求：macOS 上已安装 Xcode Command Line Tools（提供 `python3`），可访问网络（下载约 32 MB）。

```bash
# 1. 获取本仓库（或直接下载 zip 解压）
git clone <你的仓库地址>
cd stardew-valley-arm64

# 2. 给你的游戏 App 打补丁（路径按实际安装位置改）
#    常见位置：~/Documents/Stardew Valley.app、/Applications/Stardew Valley.app
./patch.sh "$HOME/Documents/Stardew Valley.app"

# 3. 启动
open "$HOME/Documents/Stardew Valley.app"
```

脚本会自动备份原版到 `Stardew Valley.app.orig`。成功时输出类似：

```
Verification:
  Stardew Valley      : arm64
  libcoreclr.dylib    : arm64
  libhostfxr.dylib    : arm64
  libSDL2-2.0.0.dylib : x86_64 arm64
  libSkiaSharp.dylib  : x86_64 arm64
  libopenal.1.dylib   : arm64
```

### 回滚 / 卸载

```bash
rm -rf "Stardew Valley.app"
mv "Stardew Valley.app.orig" "Stardew Valley.app"
```
（或直接重装官方包。）

### 已验证环境

- 原版：Stardew Valley **1.6.15.24357.8705766150**（GOG macOS 安装包，Apple 开发者签名）
- 运行环境：arm64 虚拟 macOS 27.3.1（无 Rosetta 2），Apple Silicon 真机同样适用
- 实测：补丁脚本从零跑通；修改后的 App 启动、进入标题画面、开档可玩

### 限制 / 注意

- 只针对 **1.6.15（GOG 版，`com.concernedape.stardewvalley`）** 验证过；游戏更新后文件结构/依赖变化可能需要调整脚本
- **单机可玩**；GOG Galaxy 联机/成就被移除（不影响单机）
- 启动时若 macOS 提示“无法验证开发者”：到「系统设置 → 隐私与安全性」点“仍要打开”，或直接终端 `open` 该 App
- `Info.plist` 里的 `CFBundleShortVersionString` 显示 `1.08` 是历史遗留值，不代表版本
- 保留 `Stardew Valley.app.orig` 以便回滚；不要删除它

### 致谢 / 许可

- 脚本与文档：[MIT](LICENSE)
- `libs/` 内开源库（详见 [libs/SOURCES.md](libs/SOURCES.md)）：SDL2 (zlib)、SkiaSharp 原生库 (MIT/BSD)、OpenAL Soft (LGPL-2.1)
- 运行时与 apphost：.NET（MIT，Microsoft）
- 《Stardew Valley》© ConcernedApe；本项目与原作者/发行商无关，仅供已购买正版的用户做兼容性修改

---

## English summary

**Make the x86_64-only Stardew Valley 1.6.15 macOS build run on arm64 macOS without Rosetta 2** (e.g. a virtualized arm64 macOS) — the game dies with `Bad CPU type in executable` because it needs Rosetta.

`patch.sh` performs an architecture port in place on **your own purchased copy**:

- swaps the bundled .NET 6.0.32 x64 runtime for the official **osx-arm64** runtime
- binds an **arm64 apphost**
- flips the PE `Machine` field of six x64 ReadyToRun managed DLLs from `0x8664` to `0xAA64` so the CLR skips their x64 native code and JITs the IL
- replaces x64 native libs with arm64/universal ones: SDL2 2.32.10, SkiaSharp native (Skia m88), OpenAL Soft 1.25.2 (`libs/`)
- removes the x86-only GOG Galaxy + FAudio dylibs (single-player only)
- ad-hoc re-signs the bundle, backing up the original to `Stardew Valley.app.orig`

Usage:

```bash
./patch.sh "/path/to/Stardew Valley.app"
open "/path/to/Stardew Valley.app"
```

Requirements: the GOG 1.6.15 macOS build (tested), arm64 macOS, Xcode CLT (`python3`), network. No game files are hosted here; you must own the game. Tested end-to-end on arm64 virtual macOS 27.3.1 without Rosetta. **Not** verified on other game versions or Steam builds. Rollback: replace the patched app with the `.orig` backup. See [AI_README.md](AI_README.md) for a machine-oriented runbook.
