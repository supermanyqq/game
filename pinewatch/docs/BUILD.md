# 从源码制作 Android 试玩包

版本 0.10.0 使用 Godot 4.7.2 Standard、GDScript 和 OpenGL 兼容性渲染器。唯一的导出预设为 Android。以下命令在 Linux x86_64 的 Bash 中验证。

## 取得源码

```bash
git clone --branch main --single-branch https://github.com/supermanyqq/game.git
cd game/pinewatch
git rev-parse HEAD
```

如果手里有源码 ZIP，解压后进入包含 `project.godot` 的 `pinewatch` 目录即可。游戏运行时不下载资源。脚本、模型生成器、音频、字体、界面图和许可均在工程内。无需从其他会话找临时文件。

## 编辑器和测试

用 Godot 导入 `project.godot`，按 F5 在开发机上调试。鼠标左键与触控共用输入逻辑。可设置 `GODOT_BIN` 指定引擎路径，默认为 `godot`。

```bash
./tools/test.sh
./tools/test.sh --full
./tools/test.sh --full --visual
```

第一条包含导入、入口脚本、路径、战斗规则、存档和术法连携。第二条还会生成安卓资源、跑关卡与演练、检查演示脚本。第三条还需显示器和 OpenGL 上下文，输出逐场景截图和日志到 `build/checks/`。没有桌面时可以使用下面的命令。

```bash
xvfb-run -a -s '-screen 0 1920x1080x24 -extension MIT-SHM' ./tools/test.sh --full --visual
```

### Android 导出

1. 安装匹配版本的 Godot Android 导出模板。配置编辑器设置中的 Java SDK Path 和 Android SDK Path。建议安装 OpenJDK 17 或 21，在命令行确认 `java` 和 `keytool` 可用。
2. 安装 Android SDK 平台、Platform-Tools 和 Build-Tools。设置 `ANDROID_HOME` 指向 SDK 根目录，设置 `JAVA_HOME` 指向 Java 根目录。脚本默认使用最新的本地 Build-Tools，也可以用 `ANDROID_BUILD_TOOLS` 指定完整目录。
3. 运行下面的命令。导出使用标准 APK 模板，无需 Gradle 自定义构建。

```bash
./tools/build_android.sh --trial
adb install -r build/Pinewatch-0.10.0-trial.apk
```

试玩脚本会在工程外生成一份本机测试密钥，后续复用。可通过 `PINEWATCH_TRIAL_DIRECTORY` 指定已有本机测试密钥所在的目录。保留同一份密钥才能覆盖安装自己签名的版本。卸载会清除本地进度，遇到签名冲突请先确认原因。

这次构建使用 OpenJDK 21 的运行时工具、Python 3.12、Android SDK Platform 35 和 Build-Tools 35.0.0。Godot 的标准 Android 模板声明目标 API 36。编辑器找不到同版构建工具时会提示使用 35.0.0。导出后 `tools/verify_apk.py` 用 Android SDK 检查 v2/v3 签名、16 KB ZIP 和原生库段对齐、清单、版号、权限、架构、资源及许可证。目标设备为 API 24+、OpenGL ES 3、arm64-v8a 或 x86_64。

### 演示与素材

```bash
mkdir -p build
touch build/.gdignore
godot --headless --import
godot --headless -s tests/reel.gd -- --audit
godot --resolution 1280x720 --disable-vsync --fixed-fps 30 \
  --write-movie build/showcase.avi -s tests/reel.gd
```

演示用脚本串联真实关卡片段。前置波次通过测试玩家的建塔、施法和选祝福操作推进，结尾跳过部分战斗时间，结算使用战斗结果。影片录制运行在桌面引擎中。关卡说明里的 `dragon.png` 取自该片段，`first.png`、`drill.png`、`ice.png` 和下方两张图来自 Android 模拟器。

- `core/` 内的 `trails.gd`、`waves.gd` 和 `battle.gd` 分别控制关卡路线、出怪时刻和固定步长模拟。预览与实战使用同一份出怪表。
- `view/` 和 `tools/bake.gd` 从相同的生成器制作 16 个岛屿、54 个角色变体和 24 个塔变体。脚本构建时会生成 `art/baked/`。编辑器调试默认实时生成模型。
- `main.gd` 和 `ui/` 处理触控、选关、战斗界面、图鉴和应用生命周期。存档逻辑见 `core/profile.gd`。测试使用独立存档或关闭持久化。
- 改动路网后运行 `godot --headless -s tools/paths.gd` 刷新道路纹理。改动模型后可用带渲染器的 `godot -s tools/portraits.gd` 生成头像图集。更新中文文案后用 `python3 tools/font.py /path/to/NotoSansCJK-Bold.ttc` 重建 Woodland SC 字体子集，需要 FontTools。修改资源后再执行导入。
- 原创音频生成脚本为 `tools/score.py`，需要 NumPy、SciPy 和支持 libvorbis 的 FFmpeg。已提交三首循环配乐和 27 个音效。标题、章节插图、图标与角色插画含生成式美术。代码绘制实际 3D 战斗场景和动画。
- `legal/` 保存引擎、第三方库和字体许可。测试、构建脚本、截图与开发文档不进入 APK。

## 本次验证范围

| 项目 | 结果 |
| --- | --- |
| 无渲染器检查 | 路径 38,882 项、战斗规则 25,866 项、存档 17 项、连携 63 项通过 |
| 战役与英雄 | 每种模式 16 关 × 三个难度，共 96 组。标准难度两种模式均能全关三星 |
| 无尽 | 标准难度 16 张图均守过第 5 波，未验证无限时长 |
| 单波演练 | 48 组均有可通关打法，标准 16 关均能三星。相同开场不操作仅 2 关过关、0 关三星 |
| 渲染 | 16 张图实时与预烘焙对照帧的平均差为 0，图鉴检查 230 项，首领动作检查 423 项 |
| 触控 | 1280×720、1600×720 带安全区、1024×768 三轮，每轮 2,021 项断言 |
| 安卓覆盖安装 | Android 8.0 x86_64 模拟器，960×480。恢复第 1 关第 3 波，进入四门演练，施放冰雪风暴与火球，用裁决落雷打断夜袭 |

自动玩家用固定种子和游戏公开操作寻找通关路线。结果只说明存在可行打法，玩家难度体验还要靠真实试玩评估。

| 夜袭蓄力，选中裁决落雷 | 破招后护盾消失，出现易伤计时 |
| --- | --- |
| ![夜袭](night.png) | ![破招](parry.png) |

## 发行前

`./tools/build_android.sh --release` 支持用自己的证书导出 APK。需通过本机的安全配置提供 `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`、`GODOT_ANDROID_KEYSTORE_RELEASE_USER`、`GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`，密钥文件和密码均应留在仓库外。此次仅验证了 `--trial`。

正式发行前应确定包名、升级签名和发行渠道，核对渠道需要的提交格式、隐私与内容分级要求，复核名称及美术等素材权利。还需覆盖不同厂商的 ARM64 设备、切后台与低内存恢复、异形屏、持续高波次的发热与帧率。模拟器结果无法替代这些验证。
