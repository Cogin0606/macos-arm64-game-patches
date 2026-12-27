# Hades II — macOS 全屏频闪修复 (arm64 / 虚拟 GPU)

[中文](#中文说明) | [English summary](#english-summary) | [AI / agent guide](AI_README.md)

---

## 中文说明

修复《Hades II》(Hades 2) macOS arm64 版在**虚拟 GPU 环境**（例如 macOS 虚拟机 / 非原生直显的 Metal 虚拟显卡，如 Adreno 830）下 **全屏游戏时画面频闪**的问题。

### 症状与原因

- 游戏原生 arm64，能启动，但全屏（Fullscreen）时画面持续频闪；切到窗口模式就不闪。
- 原因是游戏的 `ForgeMTLView` 使用 `CAMetalLayer` 走了**直通显示（direct display）**路径，这台虚拟 GPU 上该路径呈现异常；强制让这个 layer 参与窗口合成就能解决。

### 修复原理

注入一个很小的 arm64 库 `libNoDirectDisplay.dylib`（随仓库提供，附源码），在 `ForgeMTLView` 的 `initWithFrame:device:display:hdr:vsync:` 上做 method swizzle：

- 若 `[view layer]` 是 `CAMetalLayer`：
  - `opaque = YES`、`opacity = 1.0`、`cornerRadius = 0.5`、`masksToBounds = YES`
  - 加一个 1×1、黑色、opacity 0.01 的 `CALayer` 子层
- 这些改动让该 layer 不能再走 direct-display 直通扫描（强制 WindowServer 合成），频闪消失。

安装脚本会把原可执行文件改名 `Hades II.bin`，换成一个 launcher 脚本（设置 `DYLD_INSERT_LIBRARIES` 后 exec `Hades II.bin`），并对 `Hades II.bin` 做 **ad-hoc 重签**（去掉 hardened runtime，DYLD 注入才生效）。

### 用法

1. 先把 `Hades II.app` 放到**可写位置**（DMG 里的 `/Volumes/Hades II/Hades II.app` 是只读的）：

   ```bash
   cp -R "/Volumes/Hades II/Hades II.app" "/Applications/Hades II.app"
   ```

2. 安装修复：

   ```bash
   cd hades2-fullscreen-flicker
   ./install.sh "/Applications/Hades II.app"
   ```

3. 启动（**用 `open` 或双击**）：

   ```bash
   open "/Applications/Hades II.app"
   ```

脚本会自动处理，成功时输出类似：

```
Verification:
  Hades II.bin       : arm64
  libNoDirectDisplay : arm64
  Format=Mach-O thin (arm64)
  flags=0x10002(adhoc) / adhoc
Done.
```

### 回滚

- 重新从原 DMG/安装包拷贝一份 `Hades II.app` 覆盖即可；或手动恢复：

  ```bash
  cd "/Applications/Hades II.app/Contents/MacOS"
  rm -f "Hades II" libNoDirectDisplay.dylib
  mv "Hades II.bin" "Hades II"
  ```

### 备选方案（不想注入 dylib 的话）

在游戏设置里**关闭全屏、用窗口模式**（画质可调回 High），窗口模式在此环境不会频闪。对应 `~/Library/Application Support/Supergiant Games/Hades II/GlobalSettingsmacOS.sjson` 的 `FullScreen = false`。

### 重新编译 dylib（可选）

```bash
cd src && ./build.sh
```
需要 Xcode Command Line Tools（clang）。仓库 `libs/libNoDirectDisplay.dylib` 已是编译好的 arm64 版本。

### 已验证环境 / 限制

- 游戏：Hades II **1.143476** macOS arm64（GOG/学习版同结构）
- 环境：arm64 虚拟 macOS 27.3.1，Snapdragon 8 Elite / Adreno 830（无 Rosetta）
- 仅针对 Hades II 1.143476 的 `ForgeMTLView` / `initWithFrame:device:display:hdr:vsync:`；其它游戏/其它版本类名或方法签名不同，需要另做
- 本仓库**不含任何游戏文件**；需自备正版游戏

### 许可

- 脚本 / 文档 / 源码：MIT（见 [LICENSE](LICENSE)）
- 《Hades II》© Supergiant Games；本项目与 Supergiant 无关，仅供已购买正版的用户做兼容性修改

---

## English summary

Fixes **fullscreen flickering** of Hades II (macOS, arm64, build 1.143476) under virtualized Metal GPUs where the game's `CAMetalLayer` direct-display path glitches. Windowed mode is unaffected.

`install.sh` injects a small arm64 dylib (`libNoDirectDisplay.dylib`, source in `src/`) via a launcher script + `DYLD_INSERT_LIBRARIES`. The dylib swizzles `ForgeMTLView -initWithFrame:device:display:hdr:vsync:` and forces the view's `CAMetalLayer` off the direct-display path (`opaque`, `opacity=1`, `cornerRadius=0.5`, `masksToBounds`, plus a 1×1 black 0.01-opacity sublayer). The original binary is renamed `Hades II.bin`, ad-hoc re-signed (hardened runtime removed), and launched by a small script.

Usage:

```bash
cp -R "/Volumes/Hades II/Hades II.app" "/Applications/Hades II.app"   # writable copy first
cd hades2-fullscreen-flicker
./install.sh "/Applications/Hades II.app"
open "/Applications/Hades II.app"
```

Rollback: re-copy the original app, or rename `Hades II.bin` back to `Hades II` and delete the launcher + dylib. Alternative without injection: turn off Fullscreen in game settings (windowed mode). No game files are hosted here. Tested on arm64 virtual macOS 27.3.1 (Adreno 830 virtual GPU), Hades II 1.143476. See [AI_README.md](AI_README.md) for the agent runbook.
