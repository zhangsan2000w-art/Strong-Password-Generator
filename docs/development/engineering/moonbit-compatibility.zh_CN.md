# MoonBit 兼容性记录

[English](moonbit-compatibility.md) | 简体中文

本次检查日期为 **2026-11-26**，环境为 Windows x86-64，起点为仓库提交
`2f24589ae816e0fe846e438933a13f109197f0ba`，验证对象包含本地维护改动。
这份记录针对源码工作区，不代表已发布新的 Mooncakes 版本，也不代表远端 CI
已经运行这些本地改动。

## 实测工具链

[官方下载页](https://www.moonbitlang.com/download/) 指向 `latest` 稳定通道。
实际 `moon version --all` 输出如下：

```text
moon 0.1.20261119 (738607b 2026-11-19)
moonc v0.10.22+124d61d05 (2026-11-19)
moonrun 0.1.20261119 (738607b 2026-11-19)
```

Windows x86-64 工具链压缩包已与官方 `moonbit-windows-x86_64.zip.sha256`
比对，结果为
`8e552848a5c06dcce6bab725687562a689397948b7144e9087e9ffa4c1d38be4`。
配套 `core-latest.zip` 的版本标识为 `0.10.22+124d61d05`。
本次使用独立安装目录，保留原有九月工具链，没有修改全局 PATH 或 shell 配置。
固件使用 ESP-IDF **5.5.3** 与其配套 RISC-V GCC **14.2.0**，目标为 ESP32-C3。

## 维护改动

- 两个枚举的派生实现改为 `#derive(Eq, Debug)`，消除旧后缀语法的弃用警告；
  公开签名与生成策略保持原有行为。
- 当前源码最低要求提升为 `moonc >= 0.10.22`。单独检查确认 0.10.14 不识别
  `#derive`，因此不再将其列为当前源码支持的版本基线。
- 嵌入式 C 生成改为使用分包标准库 `.core` 文件，并显式导入 builtin/debug
  接口。编译器会剔除从固件导出函数不可达的定义。
- 将 `moonbit_password` 组件的 `runtime/moonbit.h`、
  `runtime/moonbit_runtime.h` 和 `runtime/runtime.c` 同步到本次验证的官方工具链；
  另外两个随项目保存的头文件内容一致。保留 Apache-2.0 声明和
  `RUNTIME_LICENSE.txt`。嵌入式运行时适配器实现新增的 `moonbit_runtime_init`
  分配器初始化入口，不引入宿主命令行或操作系统适配器。
- 统一验证脚本新增 `--portable`，保留完整静态和固件门禁，记录精确版本，并为
  两个工作流增加每周使用最新稳定工具链的检查。
- 将新工具链生成的 `pkg.generated.mbti` 产物排除在 Git 发现和发布包之外。

当前工具链接受项目已有 MoonBit 清单格式。保留现有库依赖声明与 ESP-IDF 依赖锁。

## 验证结果与复现

安装官方工具链，确保 `moon`、`moonc`、Node.js、Python 3 和 Bash 可用，
然后在仓库根目录执行：

```bash
moon version --all
./tools/validate.sh --portable
./tools/validate.sh --static
# 固件门禁之前先激活 ESP-IDF 5.5.3：
./tools/validate.sh --firmware
```

| 检查 | 结果 |
| --- | --- |
| 可移植核心库 | PASS：WasmGC、JavaScript 各 12 项测试，启用 `--deny-warn` |
| 公开 API consumer | WasmGC、JavaScript 均 PASS；工作区合计 17、19 项包含依赖和应用测试 |
| CLI | PASS：3 项 JavaScript 测试，strict 策略实际生成 24 字符密码 |
| 浏览器 | PASS：2 项 JavaScript 测试、release 构建和密码/PIN/口令短语冒烟流程 |
| 发布包边界 | PASS：`moon package --list` 不包含固件、主机工具和 CI 文件 |
| Native 适配层类型检查 | PASS，启用 `--deny-warn` |
| 补充 Native 适配层执行 | PASS：以 MinGW 编译当前生成的 C 测试驱动及匹配运行时，120/120 通过 |
| 嵌入式 C 运行时冒烟 | PASS：生产生成 C 与随项目保存的运行时和嵌入式入口成功链接，初始化与初始状态断言通过 |
| Python 主机测试 | PASS：固件布局、截屏和编译器版本门禁共 25 项 |
| GitHub 工作流 lint | PASS，使用 actionlint 1.7.12 |
| ESP32-C3 固件 | PASS：全新 ESP-IDF 构建、合并及布局/内容校验；应用 1,141,536 字节，factory 分区 8,323,072 字节，合并镜像 1,207,072 字节 |
| 标准 Windows Native 测试命令 | 缺少 MSVC，完整上游运行时拒绝 MinGW，暂时受阻 |
| 真机测试 | 本次工具链和构建未执行 |

补充 Native 测试编译了当前生成的黑盒测试 C、随项目保存的 `runtime.c`、
匹配工具链中的 `env.c`、`utf.c`、`backtrace.c` 和适配层 `host_stubs.c`。
测试选择来自 `__blackbox_test_info.json`，120 条结果记录的失败消息均为空。
这验证了同步适配层测试，不代表完整 MinGW 运行时得到支持，也不替代标准
Linux/MSVC 测试门禁。

因此不能将本机完整 `--static`/`--all` 门禁标为通过。CI 保留完整 Linux 门禁，
改动到达 GitHub 后仍需观察实际运行结果。配对、HID 输出、按键、电池和 UI
等真机验证与构建、主机测试分别记录。

已校验的固件为 `build/FoloToy-AI-Passport-full.bin`，烧录起始偏移为 `0x0`。
本次没有烧录或进行真机测试。

SHA-256: `efde376a540c50b7f54c806860ed9be4dcd85e158748a70a9ac32acbddc4a248`.
