# AI Quick Start

## 简介

`ai-quick-start` 是一个面向 Windows 的一次性临时 AI 聊天脚本。只需在 PowerShell 中执行一行命令，即可进入支持流式输出的对话；退出后不会在本机留下聊天记录、配置文件或临时文件，PSReadLine 历史中的相关条目也会被清理。

脚本通过 `Invoke-Expression` 在当前 PowerShell 会话中运行，退出时会正常返回，不会关闭你的终端窗口。

## 环境要求

- Windows PowerShell 5.1 或更高版本
- 能够访问所配置 API 端点的网络
- 一个可用的 API Key

## 使用方法

在 PowerShell 中粘贴并运行：

```powershell
$env:AIQS_API_KEY='sk-...'; irm https://raw.githubusercontent.com/agents-group/ai-quick-start/main/chat.ps1 | iex
```

将 `sk-...` 替换为你的真实 API Key。脚本启动后会显示当前模型、API 地址和可用命令。

如需覆盖默认模型或 API 地址，可在运行前设置对应环境变量：

```powershell
$env:AIQS_MODEL='your-model-name'
$env:AIQS_BASE_URL='https://your-api-host/v1'
$env:AIQS_API_KEY='sk-...'; irm https://raw.githubusercontent.com/agents-group/ai-quick-start/main/chat.ps1 | iex
```

## 命令

| 命令 | 说明 |
| --- | --- |
| `/exit` 或 `/quit` | 结束对话并清理后返回当前 PowerShell 会话 |
| `/clear` | 清空本次对话在内存中的上下文历史 |
| `/model` | 显示当前使用的模型 |
| `/model <name>` | 切换后续轮次使用的模型 |
| `/help` | 显示命令列表 |

命令不区分大小写；空输入会被忽略。

## 环境变量

| 变量 | 是否必需 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `AIQS_API_KEY` | 是 | 无 | API Key。读取后会立即从当前进程环境变量中移除；缺失或为空时脚本会提示并正常返回。 |
| `AIQS_MODEL` | 否 | `workbuddy/deepseek-v4.1-flash` | 对话使用的模型，可在会话中用 `/model <name>` 继续切换。 |
| `AIQS_BASE_URL` | 否 | `https://newapi.dapeng.uno/v1` | OpenAI 兼容 API 的基础地址，末尾斜杠会被自动处理。 |

## 无本地残留机制

- 脚本通过 `irm ... | iex` 直接在内存中下载并执行，不创建脚本文件。
- 对话历史只保存在当前进程内存中，不写入磁盘。
- `AIQS_API_KEY` 在读取后立即从环境变量中删除，避免被子进程继承。
- 启动时和退出时都会清理 PSReadLine 历史文件：只删除包含当前 Key 或 `ai-quick-start` 的行，其余行保持原样和顺序；文件以 UTF-8（无 BOM）写回，且仅在确有删除时写回。
- 退出时执行 `Clear-History` 和 PSReadLine 内存历史清理，并在输出未被重定向时清屏。
- 脚本不会创建配置文件、日志文件或临时文件。

## 注意事项

- API 请求会发送到配置的 new-api 服务端；服务端仍可能保留请求、计费或安全日志，这些服务端记录无法由本脚本删除。
- 运行前，Key 会出现在你粘贴的命令中，也可能在输入时显示在屏幕上；虽然脚本退出时会清理本地历史并清屏，但终端、录屏、剪贴板或系统级审计仍可能保留它。请只在当下可信的机器上运行。
- 任何获得该 Key 的人都可以在 Key 被吊销前消耗其额度。如怀疑泄露，请立即在服务端吊销或轮换 Key。
