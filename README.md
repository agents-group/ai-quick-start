# AI Quick Start

## 简介

`ai-quick-start` 是一个面向 Windows 的轻量级命令行 AI 助手。只需在 PowerShell 中执行一行命令，即可进入支持流式输出的对话；模型还可以在每次确认后，通过 `run_powershell` 工具在你的本机执行 PowerShell 5.1 命令，用于检查和配置 Windows AI 开发环境。

脚本默认保持“仅聊天”的临时模式：对话历史只保存在内存中，退出后不会在本机留下聊天记录、配置文件或临时文件；PSReadLine 历史中的 Key 和启动命令也会被清理。只有在你明确确认启动设置或手动执行 `/setup` 后，脚本才会持久化安装 ChatGPT 桌面端并写入 Codex 配置。

脚本通过 `Invoke-Expression` 在当前 PowerShell 会话中运行，退出时会正常返回，不会关闭你的终端窗口。

## 环境要求

- Windows PowerShell 5.1 或更高版本
- 能够访问所配置 API 端点的网络
- 一个可用的 API Key
- 如需使用自动安装设置流程，需要可用的 `winget`

## 使用方法

在 PowerShell 中粘贴并运行：

```powershell
$env:AIQS_API_KEY='sk-...'; irm https://raw.githubusercontent.com/agents-group/ai-quick-start/main/chat.ps1 | iex
```

将 `sk-...` 替换为你的真实 API Key。脚本启动后会显示当前模型、API 地址、工具状态和可用命令。

如需覆盖默认模型或 API 地址，可在运行前设置对应环境变量：

```powershell
$env:AIQS_MODEL='your-model-name'
$env:AIQS_BASE_URL='https://your-api-host/v1'
$env:AIQS_API_KEY='sk-...'; irm https://raw.githubusercontent.com/agents-group/ai-quick-start/main/chat.ps1 | iex
```

## Agent 工具能力

脚本注册了一个 OpenAI function-calling 工具 `run_powershell`，用于在用户的 Windows 机器上执行 PowerShell 5.1 命令：

- 每次执行命令前，脚本都会展示完整命令，并询问 `Run this command? [y/N/a]`。
- `y` 表示只执行这一次；`a` 表示本次会话中后续命令都直接执行，不再逐条确认；其他输入或空输入表示拒绝执行。
- 会话内的 `a`（allow-all）在 `/clear` 后仍然保留；可用 `/tools off` 彻底关闭工具，`/tools on` 重新开启，直接输入 `/tools` 查看当前状态。
- 命令在独立的 `powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand ...` 子进程中运行，子进程环境不会包含 `AIQS_API_KEY`。
- 子进程的标准输出和标准错误会合并捕获，并返回退出码；输出默认限时 120 秒，可被参数限制在 5 到 600 秒之间，超时会终止子进程。
- 用户界面只显示输出的前约 20 行预览，返回给模型的文本截断到约 8000 字符，并附带明确的截断说明。
- 如果输出或模型可见文本中出现当前 API Key，会在显示或发送给模型前替换为 `[redacted]`。
- 每条用户消息最多允许 15 轮工具调用；超过后会停止并返回输入提示。

模型在较早的上下文中仍能看到之前的工具调用和结果。使用 `/tools off` 后，请求中不再发送 `tools` 定义。

## 启动设置与 /setup

交互式启动时，脚本会通过本地 Appx 包即时检查是否安装了 ChatGPT 桌面端（`Get-AppxPackage`，名称或包族名匹配 `ChatGPT` 或 `Codex`）：

- 已检测到：显示一行状态后直接进入聊天。
- 未检测到：先提示是否安装并配置 API Key，并明确说明这会安装应用、写入 `~/.codex/config.toml` 并下载模型目录（有意持久化）。只有回答 `y` 才会进入设置流程；其他输入直接进入仅聊天模式。
- 设置 `AIQS_SKIP_SETUP_PROMPT=1` 可完全跳过启动检测和安装提示，直接进入聊天；它不影响 `/setup`，也不覆盖 `AIQS_SETUP=1` 的强制设置（同时设置时以强制设置为准）。
- 管道输入（stdin 被重定向）时默认跳过启动提示，直接进入聊天。设置 `AIQS_SETUP=1` 可强制先运行设置流程，其计划确认会从后续 stdin 行读取。
- 无论是否检测到桌面端，都可以在聊天中输入 `/setup` 随时运行设置流程。

`winget` 只会在你确认启动设置、`/setup` 计划或 `AIQS_SETUP=1` 计划后调用。

设置流程是确定性的脚本步骤，不由模型临时决定：

1. 展示编号步骤计划，并在做任何修改前请求一次 `[y/N]` 确认；拒绝则不做任何更改并返回聊天。
2. 检查 `winget`。如果缺少 `winget`，会提示先从 Microsoft Store 安装 “App Installer”，并仍然询问是否只配置 API Key；同意后仅执行配置步骤。
3. 如果未安装 ChatGPT 桌面端，执行：
   `winget install --id 9PLM9XGG6VKS -s msstore --accept-source-agreements --accept-package-agreements`
   如果已经安装，则询问是否卸载后重装（默认不重装）。`winget` 输出会实时显示，结束时如实报告退出码；失败时会显示输出尾部，并且只有再次确认后才继续配置步骤。
4. 确保 `%USERPROFILE%\.codex` 存在；如果已有 `config.toml`，先备份为 `config.toml.bak-aiqs-<yyyyMMddHHmmss>` 并告知备份文件名。
5. 下载模型目录到 `%USERPROFILE%\.codex\newapi-models.json`，并以 UTF-8（无 BOM）写入 `%USERPROFILE%\.codex\config.toml`。下载成功时配置中会包含 `model_catalog_json = "newapi-models.json"`，失败时省略该行。
6. 提示你打开 ChatGPT 应用、登录并切换到 Codex；配置需要完全重启应用后才会生效。

每次设置流程结束后，脚本会把本次设置做了什么或在哪里失败，作为一条 `system` 消息追加到当前聊天历史中，方便后续追问。

## 本地持久化与无残留

### 仅聊天模式（未确认设置且未执行 `/setup`）

- 脚本通过 `irm ... | iex` 直接在内存中下载并执行，不创建脚本文件。
- 对话历史只保存在当前 PowerShell 进程内存中，不写入磁盘。
- `AIQS_API_KEY` 读取后立即从环境变量中删除，避免被子进程继承。
- 启动时和退出时都会清理 PSReadLine 历史文件：只删除包含当前 Key 或 `ai-quick-start` 的行，其余行保持原样和顺序；文件以 UTF-8（无 BOM）写回，且仅在确有删除时写回。
- 退出时执行 `Clear-History` 和 PSReadLine 内存历史清理，并在输出未被重定向时清屏。
- 除上述 PSReadLine 历史清理外，仅聊天模式不会创建配置文件、日志文件或临时文件。

### 确认设置后（有意持久化）

只有在你确认启动设置、设置 `AIQS_SETUP=1` 或执行 `/setup` 并确认计划后，才会产生以下持久化内容：

- 通过 `winget` 安装的 ChatGPT 桌面端应用。
- `%USERPROFILE%\.codex\config.toml`：包含模型、provider、API 地址以及以 `experimental_bearer_token` 保存的 API Key。该文件以 UTF-8（无 BOM）写入。
- `%USERPROFILE%\.codex\newapi-models.json`：从项目仓库下载的模型目录；如果下载失败，配置中不会引用它。
- 如果原先已有 `config.toml`，会保留备份文件 `%USERPROFILE%\.codex\config.toml.bak-aiqs-<yyyyMMddHHmmss>`，其中可能包含旧配置或旧 Key。

这些文件和应用会保留在磁盘上，需要你自行管理或删除。设置写入的配置文件使用固定的 Codex/newapi 配置结构；运行时用 `AIQS_MODEL` 或 `AIQS_BASE_URL` 覆盖不会改写该持久化配置。

## 设置 Dry Run

设置环境变量 `AIQS_SETUP_DRYRUN=1` 后，任何设置流程（启动提示确认、`/setup` 或 `AIQS_SETUP=1` 触发的流程）都会进入干跑模式：

- 仍然先展示计划并请求 `[y/N]` 确认。
- 打印每个步骤、将要执行的 `winget` 命令，以及拟写入的 `config.toml` 内容；其中的 API Key 显示为 `[redacted]`。
- 不安装或卸载应用，不创建目录或文件，不下载模型目录，也不修改环境变量。
- 干跑结束后返回聊天循环。

示例：

```powershell
$env:AIQS_SETUP_DRYRUN='1'
$env:AIQS_API_KEY='sk-...'; irm https://raw.githubusercontent.com/agents-group/ai-quick-start/main/chat.ps1 | iex
```

## 命令

| 命令 | 说明 |
| --- | --- |
| `/exit` 或 `/quit` | 结束对话并清理后返回当前 PowerShell 会话 |
| `/clear` | 清空本次对话在内存中的上下文历史；保留系统提示、工具开关和 allow-all 状态 |
| `/model` | 显示当前使用的模型 |
| `/model <name>` | 切换后续轮次使用的模型 |
| `/tools` | 显示工具当前是开启还是关闭 |
| `/tools on` | 重新启用 `run_powershell` 工具 |
| `/tools off` | 关闭工具，后续请求不再发送 `tools` 定义 |
| `/setup` | 运行 ChatGPT 桌面端安装与 Codex 配置流程 |
| `/help` | 显示命令列表及确认提示说明 |

命令不区分大小写；空输入会被忽略。

## 环境变量

| 变量 | 是否必需 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `AIQS_API_KEY` | 是 | 无 | API Key。读取后会立即从当前进程环境变量中移除；缺失或为空时脚本会提示并正常返回。 |
| `AIQS_MODEL` | 否 | `workbuddy/deepseek-v4.1-flash` | 对话使用的模型，可在会话中用 `/model <name>` 继续切换。 |
| `AIQS_BASE_URL` | 否 | `https://newapi.dapeng.uno/v1` | OpenAI 兼容 API 的基础地址，末尾斜杠会被自动处理。 |
| `AIQS_SETUP` | 否 | 未设置 | 设为 `1` 时，即使 stdin 被重定向，也会在进入聊天前强制运行设置流程。 |
| `AIQS_SKIP_SETUP_PROMPT` | 否 | 未设置 | 设为 `1` 时跳过启动检测和安装提示，直接进入聊天；不影响 `/setup`，且 `AIQS_SETUP=1` 优先。 |
| `AIQS_SETUP_DRYRUN` | 否 | 未设置 | 设为 `1` 时，设置流程只打印计划、命令和脱敏配置，不做任何更改。 |

## 注意事项

- API 请求会发送到配置的 new-api 服务端；服务端仍可能保留请求、计费或安全日志，这些服务端记录无法由本脚本删除。
- 运行前，Key 会出现在你粘贴的命令中，也可能在输入时显示在屏幕上；虽然脚本退出时会清理本地历史并清屏，但终端、录屏、剪贴板或系统级审计仍可能保留它。请只在当下可信的机器上运行。
- 如果确认设置，API Key 会以明文形式保存在 `%USERPROFILE%\.codex\config.toml` 中；已有的配置备份也可能保留旧 Key。请妥善保护这些文件，并定期轮换 Key。
- 模型提出的命令只会在你确认后执行，但会以你当前 Windows 用户的权限运行。执行前请仔细阅读命令；选择 `a` 后，本次会话中后续所有模型提出的命令都会直接运行，不再询问，风险更高。
- 命令输出和模型可见的文本会发送给 API 服务端用于继续对话；脚本会在本地显示或发送前将出现的 API Key 替换为 `[redacted]`，但不会撤销服务端已有的日志。
- 任何获得该 Key 的人都可以在 Key 被吊销前消耗其额度。如怀疑泄露，请立即在服务端吊销或轮换 Key。
