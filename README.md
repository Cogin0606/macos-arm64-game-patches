# macos-arm64-game-patches

macOS arm64 游戏兼容性补丁集合 —— 在**虚拟化 arm64 macOS**（如 Snapdragon 8 Elite 平板/设备上的 macOS 虚拟机，虚拟 Adreno GPU）上解决游戏启动/显示问题。

> 本仓库**不包含任何游戏文件**。所有补丁都只作用于你自己拥有的游戏副本。

## 包含的补丁

| 目录 | 解决的问题 | 适用 |
|---|---|---|
| [stardew-valley-arm64](stardew-valley-arm64/) | 《星露谷物语》Mac 版是 x86_64-only，在**没有 Rosetta 2** 的 arm64 环境启动即报 `Bad CPU type in executable` | Stardew Valley **1.6.15**（GOG macOS 安装包，arm64 移植） |
| [hades2-fullscreen-flicker](hades2-fullscreen-flicker/) | 《Hades II》arm64 版在虚拟 GPU 下**全屏时画面频闪**（窗口模式正常） | Hades II **1.143476** macOS arm64 |

两个问题不是同一个原因，所以有两个独立补丁；各自目录都有完整说明、`AI_README.md`（给 AI 代理的 runbook）、`AGENTS.md`、脚本和许可证。

## 已验证环境

- macOS 27.3.1 (26C91)，arm64 虚拟 macOS（`Mac17,11`），8 核 Snapdragon 8 Elite，16 GB 内存
- GPU：虚拟 **QUALCOMM Adreno 830**（Metal），显示 1696×1200 @2x / 120 Hz
- 无 Rosetta 2（`arch -x86_64` → `Bad CPU type in executable`；`softwareupdate --install-rosetta` → 不可用）
- 两个补丁均在此环境实测：星露谷 arm64 版启动进标题画面；Hades II 全屏正常

在真 Apple Silicon Mac 上：星露谷官方 x86_64 版直接靠系统自带的 Rosetta 2 运行，不需要移植；Hades II 不需要频闪补丁。

## 快速使用

```bash
git clone https://github.com/Cogin0606/macos-arm64-game-patches.git
cd macos-arm64-game-patches

# 1) 星露谷 1.6.15（自备已安装的 App）
./stardew-valley-arm64/patch.sh "$HOME/Documents/Stardew Valley.app"

# 2) Hades II 1.143476（先把 App 放可写位置，不能是只读 DMG）
./hades2-fullscreen-flicker/install.sh "/Applications/Hades II.app"
```

各补丁的细节、回滚、限制、排错见各自 `README.md`。

## 给 AI 代理

请先读根目录的 [AI_README.md](AI_README.md)（总览 + 硬规则 + 仓库地图），再按任务进入对应子目录的 `AI_README.md` 执行。

## 许可

- 脚本 / 文档 / 源码：**MIT**（见 [LICENSE](LICENSE)）
- `hades2-fullscreen-flicker/src/NoDirectDisplay.m` 及自编译 `libs/libNoDirectDisplay.dylib`：MIT（本仓库项目）
- `stardew-valley-arm64/libs/` 内的开源库：SDL2 (zlib)、SkiaSharp/Skia (MIT / BSD-3)、OpenAL Soft (LGPL-2.1) —— 详见 [stardew-valley-arm64/libs/SOURCES.md](stardew-valley-arm64/libs/SOURCES.md)
- .NET 运行时与 apphost：MIT（Microsoft）
- 游戏本体 © 各自版权方（ConcernedApe / Supergiant Games）；与原作者、发行商无关，仅供已购买正版的用户做兼容性修改
