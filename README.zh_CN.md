# SecureGen for MoonBit

[English](README.md) | 简体中文

**SecureGen** 是一个可复用的 MoonBit 凭据生成引擎，提供类型化策略、调用方注入
随机熵、可移植应用 API 和可控内存分配的嵌入式 API。本仓库包含彼此独立的 CLI、
浏览器、外部模块及 FoloToy 固件消费者。

固件是 MoonBit 包的参考应用，不是这个项目的库边界。其他项目可以直接导入
`zhangsan2000w-art/moonbit-securegen`，而不依赖 ESP-IDF、FoloToy、LVGL、BLE、
文件系统或网络。

一页申报材料见 [SecureGen for MoonBit 申报说明](docs/competition/APPLICATION.zh_CN.md)。
审查时可先阅读[审查者快速验证指南](docs/competition/REVIEW_GUIDE.zh_CN.md)，再运行：

```bash
moon test -p zhangsan2000w-art/moonbit-securegen \
  --target wasm-gc --release --deny-warn
moon -C examples/consumer test --target js --release --deny-warn
moon run src/cmd/securegen --target js --release -- --profile strict --length 24
```

## 安装与使用

当前源码要求 `moonc` 0.10.22 或更高版本。在新建或现有 MoonBit 项目中添加已发布模块：

```bash
moon add zhangsan2000w-art/moonbit-securegen
```

在消费者的 `moon.pkg` 中导入根包：

```moonbit
import {
  "zhangsan2000w-art/moonbit-securegen" @securegen,
}
```

再注入目标平台提供的密码学安全随机源：

```moonbit
let policy = @securegen.PasswordPolicy::standard()
match @securegen.generate_password(policy, secure_random_u32) {
  Ok(password) => println(password)
  Err(message) => println("generation failed: \{message}")
}
```

完整的独立模块样例位于
[`examples/consumer`](examples/consumer/README.zh_CN.md)。CLI 与浏览器示例提供
可立即运行的应用路径。

## FoloToy 参考应用

固件启动后直接进入生成器，不联网、不保存密码历史，也不重新定义系统电源键。只有用户明确选择**发送**后，当前生成结果才会通过已配对且加密的 BLE HID 键盘连接离开设备。

嵌入式应用是一款面向 FoloToy AI Passport 的离线三键强密码生成器。固件启动后直接
进入生成器，不联网、不保存密码历史；只有用户明确选择**发送**后，当前结果才会通过
加密的 BLE HID 连接离开设备。

### 固件功能

- **随机**：6～30 个可显示 ASCII 字符，默认长度 10；字母始终开启，可选数字和符号。开启的可选字符类别保证至少出现一个。
- **易记**：3～6 个离线单词，默认 4 个；支持首字母大写、完整单词或四字符缩写，以及 `-`、`.`、`_` 分隔符。
- **PIN**：4～12 位十进制数字，默认 6 位。
- **输入**：只使用 `UP`、`DOWN`、`OK`。`OK` 用于进入或确认编辑、切换布尔值及生成；编辑数值时长按 `UP` / `DOWN` 可连续增减；长按 `OK` 可取消当前编辑，未编辑时直接切换主题；未编辑时长按 `DOWN` 进入设置页。
- **反馈**：成功双音的频率、时长、包络和 PCM 样本由 MoonBit 生成，C 音频任务只负责非阻塞播放；可在设置页关闭成功音效。
- **BLE 键盘**：与名为 `FoloPassKey` 的设备直接配对，无需输入配对码；将光标放入电脑或手机的目标输入框，再选择**发送**，密码会按美式键盘布局直接输入。绑定连接仍会加密，但 Just Works 配对不提供中间人认证。
- **显示**：可切换的 240×320 赛博朋克与蓝天白云主题；中文采用 17px、4bpp、强提示字体子集；MoonBit 视图模型决定参数槽位、焦点、布局、主题与设置状态、强度颜色及电量显示策略。
- **核心**：生成策略、无偏随机索引、输出后置校验、熵与强度、应用状态、设置输入策略、视图模型、电池策略和声音合成都由 MoonBit 实现。

## 可复用引擎与应用

项目现在以库为核心划分边界，不再只把生成能力作为固件内部实现：

- [`src`](src/api.mbt) 是仓库根模块中的平台无关 MoonBit 包；其
  [API 指南](docs/api/README.zh_CN.md)介绍类型化 `PasswordPolicy`、返回 String 的
  应用 API、可控内存分配的嵌入式 API，以及由调用方注入的随机源。
- [`src/cmd/securegen`](src/cmd/securegen/main.mbt) 是通过
  `moonbitlang/core/env` 使用宿主密码学随机源的独立 MoonBit 应用，支持策略、长度、
  PIN 和批量生成。
- [`examples/consumer`](examples/consumer/README.zh_CN.md) 是通过版本化依赖消费根库的
  独立 MoonBit 模块，并提供跨模块集成测试。
- [`src/cmd/web`](src/cmd/web/main.mbt) 与
  [`examples/web`](examples/web/README.zh_CN.md) 组成浏览器消费者：MoonBit
  负责凭据流程，适配层只提供 DOM 与浏览器密码学随机数。
- AI Passport 固件是第二个真实应用。它的稳定 C ABI 现在把密码、PIN 和 Passphrase
  生成委托给 `securegen`，C 继续负责硬件随机熵与设备 I/O。

这样，Native、Wasm、浏览器、命令行和嵌入式消费者可以共享同一引擎，而不依赖
ESP-IDF、LVGL、BLE 或 FoloToy 代码。

## 设置与持久化

- 主界面未处于编辑状态时，长按 `OK` 在赛博朋克与蓝天白云主题之间切换；长按 `DOWN` 进入设置页。
- 使用 `UP` / `DOWN` 选择 **Theme** 或 **Sound**，按 `OK` 修改当前选项，长按 `OK` 返回主界面。
- **Theme** 可在赛博朋克深色界面与蓝天、白云、草地界面之间切换。
- **Sound** 控制成功音效，不影响密码生成。
- 主题、声音偏好以及最多三条 BLE 绑定记录存储在 ESP-IDF NVS；生成的密码和密码历史始终不会持久化。
- NVS 不可用时，修改仍在当前会话生效，固件会记录告警；应用不会自动擦除整个 NVS 分区。

## MoonBit 主体实现

当前仓库有 5,230 行物理生产 `.mbt` 与 2,970 行 MoonBit 测试与应用代码，共 8,200 行，分布在 46 个纳入版本管理的 MoonBit 文件中。排除测试、应用、空行和注释后，生产 MoonBit 有效代码为 3,823 行：根库 777 行，固件适配层 3,046 行。`tools/check_repo.py` 会同时扫描根库与固件适配层，并独立检查生产实现不少于 1,000 有效行；测试与应用不能用于凑这个门槛。

有效生产行数可用
`python tools/check_repo.py` 复核，各测试套件的用例数见[测试](#测试)小节的
`moon test` 命令，提交数用 `git rev-list --count HEAD` 复核。

MoonBit 生产模块直接进入 ESP-IDF 构建，并被固件调用：

- 密码、PIN、Passphrase 算法及启用字符类别保证；
- RandomSource 抽象、rejection sampling 和生成后安全校验；
- 参数约束、熵估算与强度分级；
- NAVIGATION / EDITING 状态机与配置差异判断；
- 设置焦点、按键手势映射、主题选择与声音策略；
- UI 参数槽位、坐标、焦点、编辑态和值的视图模型；
- CW2017 原始读数到可显示电量的纯策略；
- BLE 键盘状态、发送资格，以及完整可打印 ASCII 到 USB HID 报告的映射；
- 成功双音序列、淡入淡出包络和 PCM 样本生成。

C 只保留 ESP-IDF/BSP 初始化、LVGL 控件绘制、I2C 原始读数、FreeRTOS 调度、NVS 持久化适配、NimBLE HID 传输、音频写入、安全随机源及 Flash 词库访问。

## 上游项目与来源说明

本项目基于开源的 [FoloToy AI Passport](https://github.com/FoloToy/ai-passport) 固件与硬件支持工程进行开发。

上游 FoloToy AI Passport 项目采用 MIT License。
本仓库继续保留其原始版权与许可证声明。

各组件的来源、许可证，以及承载对应声明的仓库内文件，逐项清单见[一页申报材料](docs/competition/APPLICATION.zh_CN.md#来源移植与许可证)。

本仓库在此基础上新增了面向 MoonBit Hackathon 2026 的 MoonBit 密码生成核心、产品逻辑、交互设计、UI、测试、文档及相关固件修改。

## 工具链

- ESP-IDF 5.5.3，目标为 `esp32c3`
- `moonc` 0.10.22 或更高版本，并支持 native/C 后端；`moon` 与 `moonc`
  位于 `PATH`
- Python 3

静态门禁运行 [`tools/check_moonc_version.py`](tools/check_moonc_version.py)，
在检查或测试项目前拒绝旧编译器。ESP-IDF 构建会调用
[`tools/generate_moonbit.py`](tools/generate_moonbit.py)，把可复用
`securegen` 包和固件适配包分别编译为可移植 C，再链接到
`moonbit_password` ESP-IDF 组件。生成的 C 是构建产物，不进入 Git。

GitHub Actions 安装 MoonBit 的 `latest` 稳定通道，因为官方 CDN 不保证带日期的
CLI 历史包长期可下载。最低版本门禁可避免 `latest` 意外解析到低于当前源码要求的版本，
每次运行也会打印实际工具版本。

最近一次兼容性检查日期为 2026-11-26，使用 `moonc 0.10.22+124d61d05` 与
`moon 0.1.20261119`。验证结果、运行时来源及平台限制见
[兼容性记录](docs/development/engineering/moonbit-compatibility.zh_CN.md)。
Windows Native 主机测试需要 MSVC，MinGW 无法构建当前完整 MoonBit 运行时；
WasmGC/JavaScript 消费者无需 C 编译器。ESP32-C3 固件使用独立的 ESP-IDF
RISC-V 编译器和随项目保存的嵌入式运行时。

## 测试

无需安装 ESP-IDF 或 C 编译器，即可验证可移植库与应用示例：

```bash
./tools/validate.sh --portable
```

运行完整静态检查和主机测试：

```bash
./tools/validate.sh --static
```

也可单独运行 MoonBit 核心测试：

```bash
moon check --target wasm-gc --deny-warn
MOONBIT_NEW_NATIVE=0 moon -C examples/folotoy-ai-passport/moonbit \
  check --target native --deny-warn
MOONBIT_NEW_NATIVE=0 moon -C examples/folotoy-ai-passport/moonbit \
  test --target native --release
```

可复用包还提供不依赖固件后端的 WasmGC 门禁：

```bash
moon test -p zhangsan2000w-art/moonbit-securegen \
  --target wasm-gc --release --deny-warn
moon run src/cmd/securegen --target js --release -- --profile strict --length 24
```

确定性随机源只用于测试。CLI 使用宿主密码学随机源；固件随机数通过 C FFI 进入 ESP32 适配器。

## 构建

激活 ESP-IDF 5.5.3，确认 MoonBit 位于 `PATH`，然后运行：

```bash
./tools/validate.sh --firmware
```

运行全部门禁：

```bash
./tools/validate.sh
```

固件门禁会使用全新的临时构建目录，执行 `idf.py build`，再用 `idf.py merge-bin` 生成合并镜像，检查各镜像偏移及分区边界，最后只复制验证通过的文件到：

```text
build/FoloToy-AI-Passport-full.bin
```

`build/FoloToy-AI-Passport.bin` 只是应用单镜像，不能代替合并完整固件。

Windows 可在 ESP-IDF PowerShell 激活环境后进入 Git Bash。如果 Microsoft Store 的 `python3` 别名不可用，可显式传入 ESP-IDF Python：

```bash
PYTHON='D:/path/to/idf-python/Scripts/python.exe' ./tools/validate.sh --static
```

如果受限 Windows 环境无法写入已配置的 ccache 目录，可在固件门禁中设置 `IDF_NO_CCACHE=1`；CI 默认仍启用 ccache。

## 烧录

合并镜像从 `0x0` 写入：

```bash
python -m esptool --chip esp32c3 --baud 460800 \
  --before default-reset --after hard-reset \
  write-flash 0x0 build/FoloToy-AI-Passport-full.bin
```

也可使用 AI Passport 官方网页烧录器选择同一个 `-full.bin` 文件。编译成功或烧录完成不能证明 UI、按键、字体、电源行为和 RNG 适配器已经通过真机验收。

从 `0x0` 烧录合并镜像可能重置 NVS。完成首次烧录后，日常开发如果需要保留已有主题和声音偏好，请使用分段 `idf.py flash`。

## 离线词库与字体

- 易记模式内置 Electronic Frontier Foundation 的 1,296 词 [EFF Short Wordlist for Passphrases #1](https://www.eff.org/files/2016/09/08/eff_short_wordlist_1.txt)，按 CC BY 3.0 US 署名使用。仓库内源文件 SHA-256 为 `8f5ca830b8bffb6fe39c9736c024a00a6a6411adb3f83a9be8bfeeb6e067ae69`。
- 构建时代码生成器将单词打包为一个以 NUL 分隔的常量字节块和 16 位偏移表。数据保留在 Flash 中，启动时不会整体加载进 RAM。
- 中文 LVGL 字形子集由 Noto Sans SC 生成，OFL 1.1 声明位于 [`assets/fonts/NotoSansSC-OFL.txt`](assets/fonts/NotoSansSC-OFL.txt)。固件仅编入 ASCII 和 V1 界面需要的中文字形；当前子集使用 17px、4bpp 和强 autohint 改善小屏笔画粗细。
- 字形子集使用 LVGL 压缩字体格式，因此 `examples/folotoy-ai-passport/sdkconfig.defaults` 启用 `CONFIG_LV_USE_FONT_COMPRESSED=y`。如果面板和生成结果正常，但标题、模式与按钮文字为空白，请按默认配置重新构建，并确认生成的 `sdkconfig` 包含该选项。
- 随固件编译的 MoonBit runtime 文件保留 Apache-2.0 声明，见 [`examples/folotoy-ai-passport/components/moonbit_password/RUNTIME_LICENSE.txt`](examples/folotoy-ai-passport/components/moonbit_password/RUNTIME_LICENSE.txt)。项目自有代码沿用仓库 MIT License。

## API、版本、设计与安全

- [一页申报材料](docs/competition/APPLICATION.zh_CN.md)
- [审查者快速验证指南](docs/competition/REVIEW_GUIDE.zh_CN.md)
- [公开 API 指南](docs/api/README.zh_CN.md)
- [语义化版本与 Mooncakes 发布约定](docs/api/VERSIONING.zh_CN.md)
- [架构与决策记录](docs/application/ARCHITECTURE.zh_CN.md)
- [安全模型与限制](docs/application/SECURITY.zh_CN.md)
- [AI 使用说明](docs/application/AI_USAGE.zh_CN.md)
- [AI Passport 官方文档索引](docs/README.zh_CN.md)

## 验证状态

当前代码定义了 139 项 MoonBit 测试：可移植根库 12 项、CLI 3 项、浏览器命令 2 项、
独立模块消费者 2 项、固件适配层 120 项。
[2026-11-26 兼容性记录](docs/development/engineering/moonbit-compatibility.zh_CN.md)
分别说明本次可移植验证、补充 Native 测试及 Windows MSVC 环境限制。
CI 会拒绝低于 0.10.22 的 `moonc`，
执行仓库与发布包边界检查，运行可移植库、CLI、浏览器、跨包、固件适配层及
25 项 Python 测试（固件布局 11 项、截屏转换 11 项、编译器版本门禁 3 项），并构建和校验合并后的 ESP-IDF 镜像。

真机侧：条带流式构建（`46a370e`）在真实 AI Passport 上启动到
`Ready: secure_random=1 buttons=1 ble_keyboard=1`，以 `FoloPassKey` 广播，面板与
CJK 字模渲染正确，并且能在键盘保持广播的同时连续应答 `FAP_SCREENSHOT_V1`。
叠在它之上的两个补丁（配对看门狗、释放键盘标签字模）目前只有构建侧证据：设备在
新镜像烧录前被拔掉了。
仍需手机与手动配合验证的：与实际主机的配对和 HID 输入、三键手势、双主题设置页、
重启后的偏好保留、声音开关与电池行为。
