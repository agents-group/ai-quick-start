# AI Quick Start

## 简介

`ai-quick-start` 是一个面向 Windows 的轻量级命令行 AI 助手。只需在 PowerShell 中执行一行命令，即可进入支持流式输出的对话；模型还可以在每次确认后，通过 `run_powershell` 工具在本机执行 PowerShell 5.1 命令。

启动时会先检测本机已有的 Agent 工具，并显示配置菜单。选择工具后，脚本会将 API Key、NewAPI 地址和默认模型直接合并写入该工具的配置文件，然后进入工具对话流程。修改已有配置前会先备份，并保留不属于本脚本的字段与其他条目。

默认保持“无残留聊天”：未确认写入配置时，对话历史只保存在内存中，不创建配置文件、日志文件或临时文件；退出时会清理 PSReadLine 历史中的 Key 和启动命令，并在不重定向输出时清屏。只有明确确认配置动作后，才会产生对应工具的持久化配置文件。

脚本通过 `Invoke-Expression` 在当前 PowerShell 会话中运行，退出时会正常返回，不会关闭宿主终端窗口。

## 环境要求

- Windows PowerShell 5.1 或更高版本
- 能够访问所配置 API 端点的网络
- 一个可用的 API Key
- 如需写入配置，本机应已存在下文列出的受支持 Agent 工具之一

## 一行使用方法

在 PowerShell 中粘贴并运行：

```powershell
$env:AIQS_API_KEY='sk-...'; irm https://raw.githubusercontent.com/agents-group/ai-quick-start/main/chat.ps1 | iex
```

将 `sk-...` 替换为你的真实 API Key。

如需临时覆盖聊天使用的模型或 API 地址，可在运行前设置：

```powershell
$env:AIQS_MODEL='your-model-name'
$env:AIQS_BASE_URL='https://your-api-host/v1'
$env:AIQS_API_KEY='sk-...'; irm https://raw.githubusercontent.com/agents-group/ai-quick-start/main/chat.ps1 | iex
```

这些覆盖只影响当前聊天会话，不会改写已写入各工具的配置。

## 启动流程

交互式启动依次执行：

1. 显示横幅：当前模型、API 地址、工具状态与命令列表。
2. 显示 `Checking for installed agent tools...` 并执行本地快速检测。
3. 显示检测到的工具菜单。
4. 根据选择写入对应工具配置，然后回到菜单。
5. 按 Enter、`0` 或 EOF 离开菜单，进入聊天。

菜单示例：

```text
Detected agent tools:
  1. Codex / ChatGPT desktop   (command: codex; found: ~/.codex/config.toml)
  2. WorkBuddy desktop         (found: ~/.workbuddy/models.json)
  a. Configure ALL detected tools
  Enter / 0. Skip, go to chat
  q. Quit
Choose:
```

- 输入编号：先展示目标文件路径和具体变更摘要，再询问 `[y/N]`。确认后写入；成功后回到菜单，并在该条目旁标记 `[configured]`。拒绝则不修改任何内容。
- 输入 `a`：先汇总所有已检测工具的目标路径和变更，只确认一次，然后按菜单顺序逐个配置。某个工具失败不会中断其他工具。
- 输入 Enter、`0` 或遇到 EOF：离开菜单并进入聊天。
- 输入 `q`：启动菜单中会正常退出脚本并执行清理；在 `/setup` 菜单中则返回聊天。
- 输入无效内容：显示简短提示并重新显示菜单。
- 没有检测到任何工具：提示未发现工具、写入配置需要本机已有受支持工具，并说明稍后仍可运行 `/setup`；随后直接进入聊天，不提供获取或部署工具的流程。

管道输入（stdin 被重定向）默认跳过启动菜单，直接进入聊天。设置 `AIQS_SETUP=1` 可强制先显示菜单，并从后续 stdin 行读取选择。设置 `AIQS_SKIP_SETUP_PROMPT=1` 可跳过启动时的检测与菜单。

在聊天中输入 `/setup` 会重新执行一次本地检测并打开同一菜单；`AIQS_SKIP_SETUP_PROMPT=1` 不影响 `/setup`。

## 工具检测

检测只使用本地 `Get-Command`、`Test-Path` 和 `Get-AppxPackage`，不访问网络，不执行外部进程，也不会在启动时下载模型目录。以下任一信号命中即视为检测到该工具：

| 工具 | 检测信号 | 写入的配置文件 |
| --- | --- | --- |
| Codex / ChatGPT desktop | `codex` 命令；`~/.codex/config.toml`；`%LOCALAPPDATA%\Programs\OpenAI\Codex`；名称或包族名匹配 `ChatGPT` 或 `Codex` 的 Appx 包 | `~/.codex/config.toml`；成功下载时另有 `~/.codex/newapi-models.json` |
| WorkBuddy desktop | `~/.workbuddy` 目录；`~/.workbuddy/models.json`；`%APPDATA%\WorkBuddy` | `~/.workbuddy/models.json` |
| CodeBuddy CLI | `codebuddy` 命令；`~/.codebuddy/settings.json` | `~/.codebuddy/models.json` 和 `~/.codebuddy/settings.json` |
| Claude Code | `claude` 命令；`~/.claude/settings.json` | `~/.claude/settings.json` |
| OpenCode | `opencode` 命令；`~/.config/opencode/opencode.json` | `~/.config/opencode/opencode.json` |

路径解析优先使用环境变量，便于测试重定向：主目录依次取 `USERPROFILE`、`HOME`、系统用户目录；`APPDATA` 缺失时回退到 `<home>\AppData\Roaming`；`LOCALAPPDATA` 缺失时回退到 `<home>\AppData\Local`。

## 各工具写入内容

所有工具统一使用以下常量：

- 默认模型：`workbuddy/deepseek-v4.1-flash`
- OpenAI 兼容 Base URL：`https://newapi.dapeng.uno/v1`
- 对话显示名：`DeepSeek V4.1 Flash (NewAPI)`

### Codex / ChatGPT desktop

- 整文件替换 `~/.codex/config.toml`（确认摘要会明确说明这一点，并保留备份）：`model = "workbuddy/deepseek-v4.1-flash"`、`model_provider = "newapi"`，以及 `[model_providers.newapi]` 下的 `name`、`base_url = "https://newapi.dapeng.uno/v1"`、`wire_api = "responses"`、`requires_openai_auth = false` 和 `experimental_bearer_token`。
- 仅在配置该工具时下载 `https://raw.githubusercontent.com/agents-group/ai-quick-start/main/newapi-models.json` 到 `~/.codex/newapi-models.json`，超时 30 秒，并显示 `Downloading model catalog...`。
- 下载成功时在 `config.toml` 中写入 `model_catalog_json = "newapi-models.json"`；下载失败时省略该行并继续写入其余配置。
- 成功后需完全重启 ChatGPT 桌面应用，或开启新的 Codex CLI 会话。

### WorkBuddy desktop

- `~/.workbuddy/models.json` 顶层是 JSON 数组。
- 按 `id` 更新或插入 `workbuddy/deepseek-v4.1-flash` 条目，包含 `name`、`url = "https://newapi.dapeng.uno/v1/chat/completions"`、`apiKey`、`supportsToolCall`、`supportsReasoning`、`maxInputTokens = 128000` 和 `useCustomProtocol = false`。
- 保留数组中的其他模型条目；文件不存在、为空或只有空白时按空数组处理。
- WorkBuddy 桌面会自动重新加载 `models.json`，无需重启。

### CodeBuddy CLI

- `~/.codebuddy/models.json` 顶层是 JSON 对象：保留其他顶层字段和 `models` 数组中的其他条目，按 `id` 更新或插入 `workbuddy/deepseek-v4.1-flash` 条目，字段包括 `name`、`vendor = "NewAPI"`、`apiKey`、`maxInputTokens = 128000`、`maxOutputTokens = 8192`、`url = "https://newapi.dapeng.uno/v1/chat/completions"`、`supportsToolCall`、`supportsImages = false` 和 `supportsReasoning`。
- 若 `models.json` 中已有非空 `availableModels` 数组且缺少该 id，则追加该 id；若该字段不存在或为空，则保持不变。新建 `models.json` 时只写 `{ "models": [...] }`。
- `~/.codebuddy/settings.json` 保留所有其他字段，并把顶层默认 `model` 设为 `workbuddy/deepseek-v4.1-flash`。
- 两个文件任一 JSON 解析失败时，整个 CodeBuddy CLI 配置中止，两个文件都不修改。
- 成功后需重启 CodeBuddy CLI 或开启新会话。

### Claude Code

- `~/.claude/settings.json` 保留所有其他字段与 `env` 中的其他键，只合并以下环境变量：
  - `ANTHROPIC_BASE_URL = "https://newapi.dapeng.uno"`（不包含 `/v1`）
  - `ANTHROPIC_AUTH_TOKEN = "<API Key>"`
  - `ANTHROPIC_MODEL = "workbuddy/deepseek-v4.1-flash"`
  - `ANTHROPIC_SMALL_FAST_MODEL = "workbuddy/deepseek-v4.1-flash"`
- 成功后需重启 Claude Code 或开启新会话。

### OpenCode

- `~/.config/opencode/opencode.json` 保留其他 provider、模型和未知字段，并合并：
  - `provider.newapi.npm = "@ai-sdk/openai-compatible"`
  - `provider.newapi.name = "NewAPI"`
  - `provider.newapi.options.baseURL = "https://newapi.dapeng.uno/v1"`
  - `provider.newapi.options.apiKey = "<API Key>"`
  - `provider.newapi.models."workbuddy/deepseek-v4.1-flash".name = "DeepSeek V4.1 Flash (NewAPI)"`
  - 顶层默认 `model = "newapi/workbuddy/deepseek-v4.1-flash"`
- 新建文件时还会写入 `"$schema": "https://opencode.ai/config.json"`。
- 成功后需重启 OpenCode 或开启新会话。

## 备份、合并与 Dry Run

- 写入前会展示目标路径和变更摘要；单个配置需确认 `[y/N]`，`a` 配置全部时只确认一次。
- 目标文件已存在时，先复制到 `<file>.bak-aiqs-<yyyyMMddHHmmss>` 并打印备份文件名。CodeBuddy 会分别备份将要改写的两个文件；Codex 会备份已存在的配置文件与模型目录。
- 除 Codex 的 `config.toml` 按既有行为整文件替换外，JSON 配置均采用合并方式：保留未知字段和其他条目，只更新脚本负责的条目，因此重复执行的结果保持一致（除新增备份文件外）。
- 若已有文件不是合法 JSON，或顶层结构与预期不符（例如 WorkBuddy 不是数组、CodeBuddy/Claude/OpenCode 不是对象），则中止该工具并打印清晰错误；不写入，也不创建备份。
- 所有 JSON 以 UTF-8（无 BOM）写入，按 2 空格缩进；单元素数组仍保持数组，空数组保持 `[]`，布尔值保持布尔类型。
- 设置 `AIQS_SETUP_DRYRUN=1` 后，每次配置动作都会先展示计划和脱敏后的拟写入内容（Key 显示为 `[redacted]`），不创建目录、不创建备份、不下载模型目录、不写入任何文件。

## 聊天命令与工具循环

| 命令 | 说明 |
| --- | --- |
| `/exit` 或 `/quit` | 结束对话并清理后返回当前 PowerShell 会话 |
| `/clear` | 清空内存中的对话上下文；保留系统提示、工具开关和 allow-all 状态 |
| `/model` | 显示当前使用的模型 |
| `/model <name>` | 切换后续轮次使用的模型 |
| `/tools` | 显示 `run_powershell` 当前是开启还是关闭 |
| `/tools on` | 重新启用 `run_powershell` |
| `/tools off` | 关闭工具，后续请求不再发送 `tools` 定义 |
| `/setup` | 重新检测 Agent 工具并打开配置菜单 |
| `/help` | 显示命令列表和工具确认说明 |

命令不区分大小写；空输入会被忽略。

`run_powershell` 工具的行为：

- 每次执行命令前，脚本会展示完整命令并询问 `Run this command? [y/N/a]`。`y` 只执行这一次；`a` 在本次会话后续命令中不再逐条询问；`n` 或空输入表示拒绝。
- 会话内的 allow-all（`a`）在 `/clear` 后仍然保留；可用 `/tools off` 关闭工具。
- 命令在独立的 `powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand ...` 子进程中运行，子进程环境不含 `AIQS_API_KEY`。
- 合并捕获标准输出和标准错误并返回退出码；默认超时 120 秒，可限制在 5 到 600 秒，超时会终止子进程。
- 终端只显示输出前约 20 行预览，返回给模型的文本截断到约 8000 字符；界面和模型可见文本中的当前 API Key 会被替换为 `[redacted]`。
- 每条用户消息最多允许 15 轮工具调用，超过后会停止并说明原因。
- 如输出或文本包含当前 API Key，会在显示或发送给模型前替换为 `[redacted]`。

## 本地持久化与无残留

### 仅聊天模式

未确认任何配置写入时：

- 脚本通过 `irm ... | iex` 直接在内存中运行，不创建脚本文件。
- 对话历史只保存在当前 PowerShell 进程内存中，不写入磁盘。
- `AIQS_API_KEY` 读取后立即从环境变量中删除，避免被子进程继承。
- 启动时与退出时清理 PSReadLine 历史文件：只删除包含当前 Key 或 `ai-quick-start` 的行，保留其余行及顺序；文件以 UTF-8（无 BOM）写回，且仅在确有删除时写回。
- 退出时执行 `Clear-History`、PSReadLine 内存历史清理，并在输出未重定向时清屏。
- 除上述 PSReadLine 历史清理外，仅聊天模式不创建配置文件、日志文件或临时文件。

### 确认配置后

只有明确确认某个工具的配置后，才会写入以下列出的持久化文件，并可能生成对应的 `.bak-aiqs-<timestamp>` 备份：

- `~/.codex/config.toml` 与 `~/.codex/newapi-models.json`
- `~/.workbuddy/models.json`
- `~/.codebuddy/models.json` 与 `~/.codebuddy/settings.json`
- `~/.claude/settings.json`
- `~/.config/opencode/opencode.json`

这些文件会保留在磁盘上，需要你自行管理或删除。

## 环境变量

| 变量 | 是否必需 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `AIQS_API_KEY` | 是 | 无 | API Key。读取后立即从当前进程环境变量中移除；缺失或为空时脚本提示并正常返回。 |
| `AIQS_MODEL` | 否 | `workbuddy/deepseek-v4.1-flash` | 当前聊天使用的模型，可继续用 `/model <name>` 切换。 |
| `AIQS_BASE_URL` | 否 | `https://newapi.dapeng.uno/v1` | OpenAI 兼容 API 基础地址，末尾斜杠会自动处理。 |
| `AIQS_SETUP` | 否 | 未设置 | 设为 `1` 时，即使 stdin 被重定向，也在进入聊天前强制显示配置菜单。 |
| `AIQS_SKIP_SETUP_PROMPT` | 否 | 未设置 | 设为 `1` 时跳过启动时的检测与菜单；不影响 `/setup`，`AIQS_SETUP=1` 优先。 |
| `AIQS_SETUP_DRYRUN` | 否 | 未设置 | 设为 `1` 时，所有配置动作只打印计划和脱敏内容，不做任何更改。 |

## 注意事项

- API 请求会发送到配置的 new-api 服务端；服务端仍可能保留请求、计费或安全日志，这些服务端记录无法由本脚本删除。
- 运行前，Key 会出现在你粘贴的命令中，也可能在输入时显示在屏幕上；虽然脚本退出时会清理本地历史和清屏，但终端、录屏、剪贴板或系统级审计仍可能保留它。请只在当下可信的机器上运行。
- 配置写入后，API Key 会按各工具读取配置的方式以明文保存在对应配置文件中（这是这些工具读取 Key 的设计），备份文件也可能包含旧 Key。请妥善保护这些文件并定期轮换 Key。
- 模型提出的命令只会在你确认后执行，但会以你当前 Windows 用户的权限运行。执行前请仔细阅读命令；选择 `a` 后，本次会话后续模型提出的命令都会直接运行，风险更高。
- 命令输出和模型可见文本会发送给 API 服务端用于继续对话；脚本会先在本地将当前 API Key 替换为 `[redacted]`，但不会撤销服务端已有的日志。
- 任何获得该 Key 的人都可以在 Key 被吊销前消耗其额度。如怀疑泄露，请立即在服务端吊销或轮换 Key。
