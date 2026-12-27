# FF Selection Translator / FF 划词翻译

选中文字，按快捷键，在原文附近查看译文。也可以直接输入中文翻成英文，或输入英文单词查询英美音标和常用释义。

| 版本 | 下载 | 快捷键 |
| --- | --- | --- |
| macOS 1.0 预览版 · macOS 14+ · Apple 芯片和 Intel | [下载 DMG](https://github.com/wmin0807/translation-plugin/releases/download/macos-v1.0-beta.1/FFTranslator-macOS-universal.dmg) · [发行说明](https://github.com/wmin0807/translation-plugin/releases/tag/macos-v1.0-beta.1) | `Control + Shift + F` |
| Chrome / Edge 扩展 v0.4.3 | [下载 ZIP](https://github.com/wmin0807/translation-plugin/releases/download/v0.4.3/FFTranslator-browser-0.4.3.zip) · [安装步骤](#安装) | 快速连按两次 `F` |

两版都需要自备 API Key，默认使用 DeepSeek V4 Flash，也支持自定义兼容接口。翻译内容会直接发给你配置的模型服务商，项目不提供中转服务器。两版可独立使用，配置分别保存。

## Mac 全局快捷键

**预览版使用本地签名，未经 Apple Developer ID 签名和公证，macOS 可能阻止打开。** 如果系统拦截，请使用下方的源码构建方式。当前已验证 Apple 芯片 Mac 上的窗口和快捷键注册，以及模拟接口的翻译流程。Intel 真机和不同应用的取词兼容性仍待验证。

1. 打开 DMG，将 `FFTranslator.app` 拖入「应用程序」，从「应用程序」启动。
2. 在菜单栏「FF 译 → 设置」填写 API Key。密钥按接口地址保存在 Mac 钥匙串。自定义接口需填写完整的 Chat Completions 地址和模型名，远程接口使用 HTTPS，本机接口也支持 HTTP。
3. 若需要自动取词，点击「开启辅助功能」，在「系统设置 → 隐私与安全性 → 辅助功能」中授权。返回应用保存设置。
4. 保持应用运行，选中文字后按 `Control + Shift + F`。可在设置中把 F 换成 G、T 或 Y。取不到选区或未授权时，可在浮窗输入或粘贴文字，按 `⌘ Enter` 翻译，按 `Esc` 关闭。应用不会自动读取剪贴板。

### 从源码构建 Mac 版

在安装了 Xcode 命令行工具和 Swift 6 编译器的 Mac 上，下载并解压源码，在项目根目录运行以下命令。测试使用模拟接口，无需密钥。

```bash
./macos/build.sh --test
open macos/build/FFTranslator.app
```

默认构建当前 Mac 架构。运行 `./macos/package.sh` 可测试并生成双架构的本地签名 DMG，输出到 `macos/build/universal/`。修改 `core.js` 或 Swift 代码后请退出应用再重新构建，系统可能要求重新授权。

## 浏览器扩展功能

- 选中文字后按 `FF` 立即翻译
- 未选中文字时按 `FF` 打开自定义输入翻译框
- 自定义输入中文时自动翻译成英文，支持简体、繁体和中英混合内容
- 手动输入单个英文单词时，显示单词、英美音标和词性释义
- 默认使用 `deepseek-v4-flash`，关闭思考模式以降低延迟
- 流式显示翻译结果
- 支持简体中文、繁体中文、英文、日文、韩文及自定义目标语言
- 支持自定义 OpenAI Chat Completions 兼容接口
- 支持复制译文、重试、`Esc` 关闭和点击外部关闭
- 按住标题栏可移动划词翻译和自定义翻译弹窗
- 支持在输入框内通过 `Shift + Enter` 或 `Cmd/Ctrl + Enter` 提交翻译，并在关闭弹窗后恢复原输入焦点和光标位置
- 兼容中文输入法开启时的物理 `F` 键
- 提供适配浏览器工具栏和扩展管理页的多尺寸图标
- 不需要账号系统，不经过项目作者的服务器

## 版本记录

| 版本 | 日期 | 主要变化 |
| --- | --- | --- |
| macOS 1.0 Beta 1 | 2026-12-27 | 首次发布独立菜单栏应用，支持全局划词与手动输入翻译。 |
| **v0.4.3** | 2026-11-14 | 在自定义翻译按钮上显示 `Shift + Enter` 快捷键提示。 |
| v0.4.2 | 2026-11-14 | 在自定义翻译框中按 `Shift + Enter` 即可提交。 |
| v0.4.1 | 2026-11-14 | 划词翻译和自定义翻译弹窗均可按住标题栏拖动。 |
| v0.4.0 | 2026-09-27 | 自定义输入时自动将中文翻译成英文，弹窗显示本次使用的目标语言。 |
| v0.3.0 | 2026-09-25 | 手动输入英文单词时显示英美音标及词性释义，复制时包含单词、音标和释义。 |
| v0.2.0 | 2026-09-05 | 新增自定义输入翻译和扩展图标，关闭弹窗后恢复网页输入框的焦点和光标。 |
| v0.1.1 | 2026-08-30 | 支持在中文输入法下按 `FF`，安装或更新后尝试在已打开的网页启用扩展。 |
| v0.1.0 | 2026-08-30 | 首版支持 `FF` 划词翻译、流式显示译文、DeepSeek 和自定义兼容接口。 |

完整记录见 [CHANGELOG.md](CHANGELOG.md)。

## 浏览器要求

- Google Chrome 88+
- Microsoft Edge 88+
- 其他支持 Manifest V3 的 Chromium 浏览器通常也可以使用

Firefox 暂未适配。

## 安装

当前版本尚未发布到 Chrome Web Store，需要通过开发者模式安装。

### 方法一：下载扩展 ZIP

1. 下载 [FFTranslator-browser-0.4.3.zip](https://github.com/wmin0807/translation-plugin/releases/download/v0.4.3/FFTranslator-browser-0.4.3.zip)。
2. 解压下载的 ZIP 文件。
3. 打开 Chrome 的 `chrome://extensions`，或 Edge 的 `edge://extensions`。
4. 开启右上角的**开发者模式**。
5. 点击**加载已解压的扩展程序**。
6. 选择包含 `manifest.json` 的项目目录。

### 方法二：使用 Git

```bash
git clone https://github.com/wmin0807/translation-plugin.git
```

然后在浏览器扩展管理页加载克隆后的目录。

安装完成后，扩展会自动打开设置页。如果没有打开，可点击浏览器工具栏中的扩展图标进入设置。

## 配置 DeepSeek

1. 前往 [DeepSeek 开放平台](https://platform.deepseek.com/) 创建 API Key。
2. 点击浏览器工具栏中的 **FF 划词翻译**。
3. 保持服务商为 **DeepSeek**。
4. 填入 API Key。
5. 模型名称保持默认的 `deepseek-v4-flash`。
6. 选择目标语言并点击**保存配置**。

DeepSeek 的接口和模型信息可参考：

- [Chat Completions API](https://api-docs.deepseek.com/api/create-chat-completion/)
- [模型与价格](https://api-docs.deepseek.com/quick_start/pricing)

## 使用

划词翻译和自定义翻译弹窗都可以按住顶部标题栏拖动。

### 翻译网页选中的文字

1. 打开一个普通网页。
2. 用鼠标选中需要翻译的文字。
3. 在 700ms 内连续按两次物理 `F` 键。
4. 等待译文在选区附近出现。

浮层支持以下操作：

- 点击**复制译文**复制结果
- 点击**重试**重新请求
- 按 `Esc`、点击关闭按钮或点击浮层外区域关闭

### 输入或粘贴文字翻译

1. 确保网页中没有选中文字。
2. 在 700ms 内连续按两次物理 `F` 键。
3. 在页面中央的输入框中输入或粘贴要翻译的内容。
4. **翻译**按钮上会显示 `Shift + Enter` 提示。按这个组合键即可提交，也可以用 `Cmd/Ctrl + Enter` 或点击按钮。单按 `Enter` 可换行。
5. 译文会在同一弹窗内流式显示；你可以复制结果、修改原文后再次翻译，或关闭弹窗。

输入单个英文单词（例如 `apple`）后，结果会显示单词、英式/美式 IPA 音标和词性释义。复制结果会包含单词、音标和释义。

输入中文（例如 `你好，请帮我确认会议时间。`）时，会自动翻译成英文，弹窗会显示本次目标语言为“英文”。简体、繁体及中英混合输入均支持；此规则只用于自定义输入，不修改已保存的目标语言。

中文通过检测汉字识别；含日文假名或韩文字母的内容仍使用设置中的目标语言，纯汉字的其他语言文本可能被识别为中文。

单词模式支持英文大小写、内部撇号和连字符；其他短语和句子仍按设置中的目标语言翻译。音标由当前配置的模型生成，无法确定时会提示不可用。

如果从网页原有输入框中触发，扩展会清理快捷键产生的多余 `f` 字符；关闭翻译弹窗后，会恢复原输入框的焦点和光标位置。

如果网页在安装扩展之前已经打开，请先刷新一次页面。

## 使用自定义模型

设置页选择**自定义**后，需要填写：

- 完整的 Chat Completions API 地址，例如 `https://api.example.com/v1/chat/completions`
- API Key
- 模型名称
- 目标语言

自定义服务必须兼容 OpenAI Chat Completions 请求格式，并支持以下基本字段：

```json
{
  "model": "your-model-name",
  "messages": [
    { "role": "system", "content": "请将下面这段文字翻译成简体中文，只输出译文。" },
    { "role": "user", "content": "Text to translate" }
  ],
  "stream": true,
  "temperature": 0
}
```

保存自定义服务时，浏览器会请求访问相应 API 域名的权限。公网接口建议始终使用 HTTPS。

## 隐私与安全

- Mac 版将 API Key 保存在系统钥匙串。浏览器版使用 `chrome.storage.local` 保存在当前浏览器配置文件中，不使用云同步。
- 本项目没有自建服务端，也没有统计或分析脚本。
- 只有在你选中文字并主动按下对应快捷键，或在手动输入框中提交翻译后，相应文字才会发送给配置的模型服务商。
- 请求不包含网页 URL、网页标题、浏览历史或历史翻译内容。
- 本地存储不等同于系统钥匙串或硬件加密。能访问浏览器用户目录或调试扩展的人仍可能读取 Key。
- 请勿在不可信电脑上保存 API Key，也不要翻译不应发送给第三方模型服务商的敏感内容。

扩展权限用途：

| 权限 | 用途 |
| --- | --- |
| `storage` | 在浏览器本地保存设置和 API Key |
| `scripting` | 安装或更新后向已经打开的普通网页补充注入脚本 |
| `https://api.deepseek.com/*` | 从扩展后台直接请求 DeepSeek API |
| 可选的 HTTP/HTTPS 域名权限 | 仅在使用自定义模型地址时按需申请 |

## 常见问题

### 选中文字并按 `FF` 没有反应

依次检查：

1. 刷新当前网页后重试。
2. 确认是在 700ms 内快速按下两次物理 `F` 键。
3. 确认当前页面不是 `chrome://`、`edge://`、Chrome Web Store 或其他浏览器保护页面。
4. 打开 `chrome://extensions`，确认扩展已经启用且没有显示错误。
5. 如果刚替换了源码，点击扩展卡片上的**重新加载**，然后再次刷新目标网页。

### 浮层提示“尚未配置 API Key”

点击扩展图标进入设置页，填写对应服务商的 API Key 并保存。

### 提示 401、余额不足或请求频率过高

这些错误来自模型服务商。请检查 Key 是否有效、账户余额和服务商的频率限制。

### 自定义 API 提示“无法连接”

请检查完整接口地址、网络状态以及保存配置时是否允许了相应域名权限。接口地址通常需要以 `/chat/completions` 结尾。

## 项目结构

```text
.
├── manifest.json       # Manifest V3 配置
├── background.js       # API 请求、SSE 流解析与配置读取
├── content.js          # 选区、FF 快捷键和翻译浮层
├── core.js             # 可测试的配置与请求构造逻辑
├── options.html        # 设置页
├── options.css
├── options.js
├── macos/              # Swift 菜单栏应用、构建脚本和测试
├── icons/              # 工具栏和扩展管理页图标
├── docs/               # 产品需求与技术设计
└── tests/              # 单元测试与浏览器测试页面
```

## 本地开发

项目没有运行时依赖。修改源码后，在扩展管理页点击**重新加载**并刷新测试网页即可。

需要 Node.js 18 或更高版本来运行检查：

```bash
npm test
npm run check
```

每次发布时，在 README 的「版本记录」中补充版本、日期和主要变化，并在 [CHANGELOG.md](CHANGELOG.md) 记录详细改动。

## 技术设计

完整需求、架构、请求格式和安全边界见 [docs/requirements-and-design.md](docs/requirements-and-design.md)。

## License

[MIT](LICENSE)
