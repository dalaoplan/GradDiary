![研究生生存日记 · 从第一颗番茄，到最后一次答辩](docs/images/cover.png)

# 研究生生存日记 · GradDiary

给在实验室里读论文、跑实验、赶组会的你。记录今天做了什么、各花了多久，周末把这些记录整理成一份可编辑的科研周报。

**v2.2.1 · macOS 13+ · Apple Silicon · 中文界面 · 本机保存**

[下载 Mac 安装包（PKG）](https://github.com/dalaoplan/GradDiary/releases/download/v2.2.1/GradDiary-2.2.1-macOS-arm64.pkg)　[图文手册](docs/guide.md)　[PDF 手册](docs/GradDiary.pdf)　[从源码构建](#从源码构建)　[发布说明](docs/release.md)

![今日概览，示例数据](docs/images/home.png)

## 从一个任务开始

- **还不知道需要多久？** 在「科研任务」新建任务，点 ▶ 正向累计时间。切到另一项再回来，继续原来的进度。
- **只想先写 25 分钟？** 点击番茄钟圆盘，选 25 分钟或输入自定义时长。按 ⌘M 收起主窗口，在菜单栏或小胶囊查看时间。
- **组会前要交周报？** 在「学习趋势 → 周报」核对完成事项、时间分布和下周计划，编辑后复制。
- **离答辩还有多远？** 点击毕业倒计时，分别看已过去的学程和已完成的目标。成长等级中还有 9 枚徽章。

## 安装

在 [v2.2.1 发布页](https://github.com/dalaoplan/GradDiary/releases/tag/v2.2.1) 下载 `GradDiary-2.2.1-macOS-arm64.pkg`，双击后点「继续」和「安装」，按提示验证身份。完成后从「应用程序」打开研究生生存日记。

如需手动安装，下载同名 ZIP，解压后将「研究生生存日记.app」拖入「应用程序」。GitHub 自动生成的 Source code 压缩包只含源码。

PKG 未签名，应用采用本地临时签名，未经 Apple 公证，macOS 可能阻止首次打开。可选择从源码构建。升级前请先在「设置 → 本地备份」导出 JSON。

## 从源码构建

在安装了 Xcode 或命令行开发工具的 Mac 上，确认可使用 Python 3 后，从仓库根目录执行：

```sh
bash scripts/build.sh
bash scripts/installer.sh  # 可选，生成安装包
open "build/研究生生存日记.app"
```

构建使用 Swift、AppKit 和 WebKit。界面和业务逻辑在 [Sources/index.html](Sources/index.html)，窗口、菜单栏、提醒及本地文件由 [Sources/main.swift](Sources/main.swift) 管理。无需服务器、Node.js 或第三方运行库。脚本产出本地临时签名包，未做 Developer ID 签名和 Apple 公证。

## 数据与隐私

- 主数据位于 `~/Library/Application Support/GradGuide/data.json`，保留最近 7 个使用日的自动备份。更换电脑前请手动导出 JSON。升级旧版会沿用同一数据目录，请勿同时运行两版。
- 核心功能可离线使用。仅在填写天气城市后向 [Open-Meteo](https://open-meteo.com/) 查询城市和天气。清空城市并保存即可关闭。天气数据来自 Open-Meteo，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。
- 截图均使用虚构记录。请勿在 Issue 中上传真实实验数据、完整备份或未公开的研究内容。

## 开发检查

界面测试在 Chrome 中运行，使用虚构记录和模拟的 macOS 消息接口。需安装 Node.js、Chrome 和 Playwright。原生菜单栏、权限和备份恢复须另行在 Mac 上验收。

```sh
npm install --no-save --package-lock=false playwright
for test in tests/*.cjs; do node "$test" || exit 1; done
```

[学习记录示例](docs/images/history.png)

## 开源许可

本项目采用 [Apache License 2.0](LICENSE)。
