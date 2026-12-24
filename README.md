# AI Quick Start

[![Verify Windows Setup](https://github.com/agents-group/ai-quick-start/actions/workflows/verify.yml/badge.svg)](https://github.com/agents-group/ai-quick-start/actions/workflows/verify.yml)

## 简介

`ai-quick-start` 是一个面向 Windows 的一行式初始化与聊天脚本。它会：

- 安装并启动 Tailscale，按用户选择长期加入或临时加入 tailnet（已连接时不会重新认证或修改 tailnet）。
- 安装并启动 Windows OpenSSH Server，设置开机自启并放行入站 TCP 22。
- 将内置的 Muse 公钥写入 `C:\ProgramData\ssh\administrators_authorized_keys`，并收紧 ACL。
- 尽力启用 Tailscale unattended 模式，最后输出可复制的连接摘要。
- 在同一个窗口中提供流式聊天命令行，并在右侧实时显示初始化进度（交互式宽终端）。
- 所有面向用户的界面、步骤、聊天提示、错误和摘要均使用简体中文。

默认聊天配置：

- Endpoint：`https://newapi.dapeng.uno/v1`
- Model：`workbuddy/deepseek-v4.1-flash`
- 聊天仅发送和接收文本：不提供本地命令执行、工具调用或更改初始化状态的能力。

脚本兼容 Windows PowerShell 5.1。`setup.ps1` 保持纯 ASCII 源码，中文界面字符串以 UTF-8 Base64 内嵌并在运行时解码；这样既能让 `powershell -File .\setup.ps1` 在任意代码页下正确读取，也能避免 Windows PowerShell 5.1 中 UTF-8 BOM 导致 `irm ... | iex` 解析失败的问题。脚本启动时会将控制台输出/输入编码设为 UTF-8（包括线性回退模式和重定向日志），聊天系统提示要求模型默认使用简体中文回复。

## 一行使用

在 PowerShell 中粘贴并运行：

```powershell
$env:AIQS_API_KEY='sk-...'; $env:AIQS_TS_AUTHKEY_LONG='tskey-auth-...'; $env:AIQS_TS_AUTHKEY_TEMP='tskey-auth-...'; irm https://raw.githubusercontent.com/agents-group/ai-quick-start/main/setup.ps1 | iex
```

请将 `sk-...` 替换为聊天 API Key，将两个 `tskey-auth-...` 分别替换为长期（非临时）和临时 Tailscale 授权密钥。未设置 `AIQS_JOIN_MODE` 时，脚本会在提权前显示中文菜单，让你选择长期加入或临时加入。只设置 `AIQS_TS_AUTHKEY` 时仍兼容旧的长期加入用法。

### UAC 授权

以普通权限运行时，脚本会在创建任何聊天界面或历史记录之前检查管理员权限。你只需在 Windows UAC 弹窗中点击一次“是”：

1. 若未设置 `AIQS_JOIN_MODE`，原窗口先显示中文加入方式菜单；选择会通过 `AIQS_JOIN_MODE`、`AIQS_TS_AUTHKEY_LONG` 和 `AIQS_TS_AUTHKEY_TEMP` 传给提升后的窗口，提升后不会再次询问。
2. 原窗口提示需要管理员权限并说明 Windows 只会询问一次。
3. 脚本使用 `Start-Process powershell -Verb RunAs` 和 `-EncodedCommand` 启动提升后的 PowerShell，重新执行同一条 `irm ... | iex`。
4. 原窗口提示已交接，随后返回，不再继续安装或进入聊天。
5. 提升后的窗口继续初始化和聊天。

如果取消或拒绝 UAC，原窗口会打印清晰失败信息并正常返回，不会以半提升状态继续。若提升后仍不是管理员，脚本不会循环提权，而是失败退出。

`AIQS_DRYRUN=1` 与 `AIQS_NONINTERACTIVE=1` 模式绝不会尝试提权。

## 环境要求

- Windows 10 或 Windows Server 2019 及以上（需要 Windows PowerShell 5.1）。
- 能访问 Tailscale 下载站点、tailnet 协调服务以及聊天 API 端点。
- 有效的 `AIQS_API_KEY`（聊天使用），以及尚未连接 tailnet 时与所选加入方式匹配的 `AIQS_TS_AUTHKEY_LONG` 或 `AIQS_TS_AUTHKEY_TEMP`（兼容旧的 `AIQS_TS_AUTHKEY`，视为长期密钥）。
- 首次安装需要管理员权限和可用的 Windows 防火墙服务。

## 安装与系统变更

固定步骤顺序与状态：

1. 管理员权限
2. 安装 Tailscale
3. 加入 tailnet（长期加入 / 临时加入）
4. 安装或启动 OpenSSH Server
5. 添加 Muse SSH 公钥
6. 连接摘要

状态标记：`[ ]` 等待、`[>]` 进行中、`[OK]` 完成、`[X]` 失败、`[-]` 跳过（已完成或 `AIQS_DRYRUN=1` 试运行）。

### Tailscale

- 检测 `tailscale` 命令以及 `%ProgramFiles%\Tailscale\tailscale.exe`、`%ProgramFiles(x86)%\Tailscale\tailscale.exe`。
- 已安装时验证 `tailscale version` 第一行并跳过安装。
- 未安装时根据 `PROCESSOR_ARCHITECTURE` / `PROCESSOR_ARCHITEW6432` 选择官方 MSI：
  - `tailscale-setup-latest-amd64.msi`
  - `tailscale-setup-latest-arm64.msi`
  - `tailscale-setup-latest-x86.msi`
- 使用 TLS 1.2 流式下载到唯一临时文件，显示 MB 和可用时的百分比，带超时与最多 3 次重试。
- 使用 `msiexec /i <msi> /qn /norestart TS_NOLAUNCH=1 TS_UNATTENDEDMODE=always` 静默安装；接受退出码 `0`、`1641`、`3010`，随后最多等待 60 秒并验证版本。
- 无论成功或失败，临时 MSI 都会在 `finally` 中删除。

### 加入 tailnet

- 脚本在提权前（除非已设置 `AIQS_JOIN_MODE`）显示中文菜单：
  - `1` 或直接回车：长期加入（设备长期保留在网络中，默认）。
  - `2`：临时加入（使用临时授权密钥，设备离线后自动退出网络）。
  - 连续 3 次无效输入后默认选择长期加入并给出中文提示。
- 加入方式由授权密钥本身决定：长期加入使用 `AIQS_TS_AUTHKEY_LONG`（单次、预授权、非临时）；临时加入使用 `AIQS_TS_AUTHKEY_TEMP`（单次、预授权、临时）。若仅设置了旧的 `AIQS_TS_AUTHKEY`，则在长期加入模式下将其视为长期密钥。
- 缺少所选方式对应的环境变量时，加入步骤会以中文错误明确写出缺失的变量名，且绝不打印密钥值。
- 若通过 `AIQS_JOIN_MODE=long|temp` 指定方式，则跳过菜单；非交互模式读取该变量并默认长期加入；试运行时只显示选择逻辑结果，不修改系统。标准输入被重定向且未设置 `AIQS_JOIN_MODE` 时，试运行默认长期加入并明确说明。
- 通过 `tailscale status --json` 检查状态。
- 当 `BackendState` 为 `Running` 且 `Self.TailscaleIPs` 包含 `100.64.0.0/10` 地址时，不重新认证，也不修改 tailnet，直接报告现有 IP 和主机名，并用中文说明“保留现有连接，现有连接的实际加入方式未知”。此时菜单仍可能已在提权前显示，但实际连接不会被替换。
- 否则使用所选方式的密钥，以当前参数格式 `--auth-key=<key>` 与 `--hostname=<sanitized-computer-name>` 加入；主机名会转为小写、仅保留 `[a-z0-9-]`、修剪连字符并限制为 63 字符，空值回退为 `aiqs-pc`。
- 支持可选的 `AIQS_HOSTNAME_SUFFIX`（仅保留 `[a-z0-9-]`，最长 20 字符）追加到主机名，便于在 CI 中按模式区分设备（例如 `-long` / `-temp`）。
- 仅在当前版本的帮助信息支持 `--timeout` 时附加 `--timeout=60s`。
- 最多轮询 90 秒，直到 `BackendState=Running` 且获得 Tailscale IPv4。
- 加入或已连接后尽力执行 `tailscale set --unattended=true`；不支持时不会使整个初始化失败。
- 不启用或使用 Tailscale SSH；远程登录由独立的 OpenSSH Server 提供。
- 三种授权密钥变量（`AIQS_TS_AUTHKEY`、`AIQS_TS_AUTHKEY_LONG`、`AIQS_TS_AUTHKEY_TEMP`）和 `AIQS_API_KEY` 都不会出现在命令输出、日志、步骤详情或聊天记录中；捕获文本会按精确值脱敏。

### OpenSSH Server 与防火墙

- 检测 `sshd` 服务；不存在时通过 `Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0` 安装。
- 若能力安装失败，自动尝试一次等价 DISM 命令并保留脱敏后的错误信息。
- 将 `sshd` 设为 `Automatic` 启动并等待 `Running`。
- 防火墙规则 `OpenSSH-Server-In-TCP` 不存在时创建；已存在或其本地化/变体规则存在时启用并确保入站、允许、TCP 22。
- 通过 `Get-NetTCPConnection`（失败时回退到 .NET TCP 监听器查询）验证 TCP 22 正在监听。

### Muse 公钥

脚本会写入以下公钥：

```text
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMj527RYGI1iVIgwGQh2ScjtllP1KAbTICc3uREvh8I9 muse-miku
```

- 目标文件：`C:\ProgramData\ssh\administrators_authorized_keys`。
- 幂等判断：只要任意有效行包含相同的密钥类型和公钥主体（忽略末尾注释及前置选项），即视为已存在。
- 仅在缺失时追加；写入为 UTF-8 无 BOM，保留已有行和换行风格。
- 使用 `icacls` 的 SID 形式（`*S-1-5-18`、`*S-1-5-32-544`）关闭继承并仅向 SYSTEM 与 Administrators 授予完全控制，避免本地化账户名问题；额外显式 Allow ACE 会被移除并复核。
- 写入后再次读取并确认公钥存在。

注意：`administrators_authorized_keys` 只对 Administrators 组成员生效。摘要中用于 SSH 的用户名应是一个管理员账户；普通用户账户不能依赖此文件登录。

### 连接摘要

初始化结束（无论成功或失败）后，步骤 6 会收集：

- 主机名
- 用户名（含适用的域）
- Tailscale IPv4
- `sshd` 状态与启动类型
- Muse 公钥是否存在
- 本次选择的加入方式（长期加入 / 临时加入）
- 可复制的 `ssh <user>@<tailscale-ip>` 命令

在交互式聊天中，完整摘要会追加到聊天区域；线性模式下会直接打印。摘要不包含 API Key 或 Tailscale 授权密钥。

## 交互界面

界面文字、步骤名称、状态详情、聊天提示、命令帮助、错误、UAC 提权提示和连接摘要均使用简体中文。保留不翻译的技术标识包括 `/help`、`/clear`、`/steps`、`/exit`、环境变量名、文件路径、模型名、URL、`sshd`、`Tailscale`、`OpenSSH` 以及内置的 `muse-miku` 公钥行。

当控制台输入输出均未重定向，且窗口宽度至少 100、高度至少 24 时，脚本使用左右分栏：

- 左侧约占 60%：聊天记录、状态消息和底部输入行。
- 右侧：标题、六个初始化步骤、ASCII 状态标记、自动换行的步骤详情，以及完成后的摘要和本次加入方式。
- 顶部有标题行和分隔线，左右之间有竖线分隔。
- 初始化和聊天流式传输都在后台/主线程配合下运行；主线程持续轮询控制台按键与共享状态，因此等待输入和等待流式响应时右侧仍会刷新。
- 分栏宽度、补空格和截断均按终端显示宽度（CJK 宽字符计 2 列）计算，而不是按字符串 `.Length`，避免中文界面导致右侧面板错位。

输入支持：

- 可打印 Unicode 字符（CJK 宽字符按 2 列计算）
- Backspace
- Enter
- Ctrl+C（尽可能通过清理路径退出）

输入缓冲区在重绘期间会保留。聊天视图只渲染放得下的最新行。

### 线性回退模式

当标准输入输出被重定向、窗口过窄或过矮时，脚本回退为线性输出：

- 在首次提示前以及每轮聊天前后打印步骤更新。
- 聊天提示为 `你`，助手回复前缀为 `AI:`；`/steps` 会显示当前加入方式（长期加入 / 临时加入）。
- 正常交互时使用 `Read-Host` 读取聊天输入；当标准输入被重定向时改用 `[Console]::In.ReadLine()` 并回显 `你: <输入>`。
- 初始化仍在后台 runspace 中运行。

如果当前 PowerShell 环境无法创建后台 runspace，脚本会明确打印提示，并在进入聊天前同步执行初始化。该限制主要影响低权限/受限宿主环境，脚本不会静默跳过初始化。

### 测试输入钩子

设置 `AIQS_CHAT_INPUT_FILE` 指向一个 UTF-8 文本文件时，脚本会按行读取该文件代替交互输入，便于 CI 确定性测试：

- 线性聊天模式下，每行依次作为一轮聊天输入；文件结束后自动退出聊天，不会卡在 `Read-Host`。
- 如果本次运行显示了加入方式菜单（例如试运行且未设置 `AIQS_JOIN_MODE`），菜单会先从该文件消费第一行，剩余行再交给聊天。
- 输入行会在记录中回显为 `你: <内容>`；空行在菜单中表示直接回车（长期加入），在聊天中会被忽略。
- 该钩子仅用于测试，不改变正常交互输入行为。

### 聊天行为与命令

聊天请求会向 `/chat/completions` 发送：

```json
{"model":"workbuddy/deepseek-v4.1-flash","messages":[...],"stream":true}
```

脚本解析 SSE 的 `data:` 行，仅追加 `choices[0].delta.content`；`reasoning_content` 会被忽略。网络或 HTTP 错误会显示在聊天中，随后继续接受输入。

每次请求都会重新生成系统提示，包含当前六个步骤的状态、详情、摘要和加入方式，因此模型可以回答初始化进度问题。系统提示明确说明：它不能执行命令、访问文件或计算机，也不能更改初始化状态，并要求模型默认使用简体中文回复（除非用户明确要求其他语言）。

聊天历史只保存在当前进程内存中，不写入文件。

| 命令 | 说明 |
| --- | --- |
| `/help` | 显示命令列表 |
| `/clear` | 清空内存中的聊天历史和显示记录 |
| `/steps` | 显示当前步骤状态与摘要 |
| `/exit` | 退出聊天并执行清理 |
| `/quit` | 同 `/exit` |

未知的 `/` 命令会提示使用 `/help`。空输入会被忽略。命令不区分大小写。

## 环境变量与模式

| 变量 | 说明 |
| --- | --- |
| `AIQS_API_KEY` | 聊天 API Key。只用于请求 `Authorization: Bearer ...`，绝不输出。 |
| `AIQS_JOIN_MODE` | `long` 或 `temp`；设置后跳过加入方式菜单。非交互模式未设置时默认 `long`。 |
| `AIQS_TS_AUTHKEY_LONG` | 长期加入（非临时）授权密钥；仅在尚未连接且选择长期加入时使用。 |
| `AIQS_TS_AUTHKEY_TEMP` | 临时加入（ephemeral）授权密钥；仅在尚未连接且选择临时加入时使用。 |
| `AIQS_TS_AUTHKEY` | 向后兼容变量；仅设置它时视为长期密钥。建议改用上面两个变量。 |
| `AIQS_NONINTERACTIVE=1` | 只执行初始化步骤，线性输出，不显示 UI、不聊天、不提权。全部必需步骤完成或已满足时退出码为 0，否则非 0。 |
| `AIQS_DRYRUN=1` | 只打印计划动作。不下载、不安装、不改服务/防火墙/密钥文件、不提权、不聊天；允许缺少密钥；标准输入被重定向且未设置 `AIQS_JOIN_MODE` 时默认长期加入并说明；退出码为 0。 |
| `AIQS_CHAT_INPUT_FILE` | 测试钩子：从指定 UTF-8 文件按行读取菜单/线性聊天输入，文件结束后退出聊天。 |
| `AIQS_HOSTNAME_SUFFIX` | 可选主机名后缀（仅保留 `[a-z0-9-]`，最长 20 字符）；CI 用 `long` / `temp` 区分两种加入方式的设备。 |
| `AIQS_ELEVATION_ATTEMPTED=1` | 内部提权保护标记，防止 UAC 提交后循环重启。通常不需要手动设置。 |

### Dry-run（试运行）示例

```powershell
$env:AIQS_DRYRUN='1'; irm https://raw.githubusercontent.com/agents-group/ai-quick-start/main/setup.ps1 | iex
```

试运行不会要求授权密钥；未设置 `AIQS_JOIN_MODE` 时会显示加入方式菜单并说明默认选择结果。

### 非交互 CI 示例

非交互模式面向 `-File` 运行，以便进程退出码可靠传播：

```powershell
$env:AIQS_NONINTERACTIVE='1'
$env:AIQS_JOIN_MODE='long'
$env:AIQS_TS_AUTHKEY_LONG='tskey-auth-...'
$env:AIQS_API_KEY='sk-...'
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
```

在 `irm ... | iex` 场景下，脚本不会用 `exit` 关闭宿主 PowerShell 窗口；非交互模式会设置 `$global:LASTEXITCODE` 并返回。只有以脚本文件方式运行且处于非交互或 dry-run 模式时，才会以 `exit` 返回进程退出码。

## 幂等性与已连接行为

脚本可重复运行：

- Tailscale 已安装：验证版本后跳过安装，并报告 `已安装：<版本>`。
- tailnet 已连接：不重新认证、不改动 tailnet，报告 `已连接，保留现有连接（现有连接的实际加入方式未知）` 和现有 IPv4/主机名。
- Muse 公钥已存在（密钥类型和主体相同，注释可不同）：不重写文件，报告 `已存在：Muse 公钥`，但仍会复核并收紧 ACL。
- OpenSSH Server 已存在：重新确保 `Automatic`、`Running`、防火墙入站 TCP 22 和监听状态。
- 已完成初始化的机器再次以非交互模式运行时，输出会包含已连接/已存在信息。

如果某个步骤失败，脚本会继续尝试后续互不依赖的步骤。例如 Tailscale 安装或加入失败时，仍会尝试配置 OpenSSH Server 和 Muse 公钥。最终成功要求管理员步骤、Tailscale 安装/就绪、tailnet 连接、`sshd` 运行/自启/监听/防火墙、Muse 公钥以及摘要全部满足。

## 安全说明

- 一行命令中的 `AIQS_API_KEY`、`AIQS_TS_AUTHKEY`、`AIQS_TS_AUTHKEY_LONG` 和 `AIQS_TS_AUTHKEY_TEMP` 是密钥。不要截图、粘贴到公开聊天、提交到仓库或写入日志；工作流也绝不回显这些环境变量的值。
- 长期加入应使用非临时、可复用或单次预授权密钥；临时加入应使用预授权 ephemeral 密钥。不要混用密钥；若缺少所选方式对应的变量，脚本会直接失败并说明缺失的变量名。
- 脚本在提权决定后尽快将所有密钥从当前进程环境变量移除，并在 `finally` 中再次清理；脚本变量在结束时置空。
- Tailscale 授权密钥通过 `--auth-key=<key>` 传给客户端，但不会打印命令行；所有捕获输出在显示或写入步骤详情前都会替换精确密钥值。聊天请求文本同样会脱敏当前密钥。
- 退出时脚本会清理 PSReadLine 历史文件中包含 `AIQS_API_KEY`、`AIQS_TS_AUTHKEY`、`AIQS_TS_AUTHKEY_LONG`、`AIQS_TS_AUTHKEY_TEMP`、一行式密钥赋值或精确密钥值的行，并尽量原样保留其他行及其换行符。
- 脚本不会把密钥写入配置文件、注册表或聊天历史。聊天历史仅存于内存。
- 当前公开仓库不包含任何真实密钥；`setup.ps1` 中内置的 Muse SSH 公钥是公开密钥，按设计可公开。README 中的 `sk-...`、`tskey-auth-...` 仅为占位符。
- 聊天内容会发送到 `https://newapi.dapeng.uno/v1`；服务端可能记录请求、计费或安全日志。若怀疑 API Key 泄露，请立即在服务端吊销或轮换。
- UAC 提升后的 `-EncodedCommand` 会在短暂时间内出现在新进程的命令行中；这是按规范实现一次性提权交接所必需的。请只在可信机器上运行，并避免在共享或受监控环境中暴露进程命令行。

## GitHub Actions 验证与 CI 范围

工作流文件：`.github/workflows/verify.yml`。它使用 `long` / `temp` 两个矩阵 job（不同主机名后缀）：

1. 静态检查：PowerShell 语法解析；确认 `setup.ps1` 为纯 ASCII 且不以 UTF-8 BOM 开头；检查禁用模式。
2. Dry-run：`AIQS_DRYRUN=1`，断言退出码为 0，并断言中文试运行输出、所选加入方式（`长期加入` / `临时加入`）和中文步骤名存在。
3. 真实初始化第 1 次：`AIQS_NONINTERACTIVE=1` 且 `AIQS_JOIN_MODE` 等于当前模式；长期 job 使用 Secret `TS_AUTHKEY_LONG` 填入 `AIQS_TS_AUTHKEY_LONG`，临时 job 使用 Secret `TS_AUTHKEY` 填入 `AIQS_TS_AUTHKEY_TEMP`。断言退出码为 0、中文模式标签与步骤名存在、输出不包含任何密钥值。
4. 状态断言：`tailscale.exe` 存在且可输出版本；`status --json` 为 `Running` 且具有 `100.64.0.0/10` 地址；`sshd` 为 `Running` 且 `Automatic`；TCP 22 正在监听；`administrators_authorized_keys` 中 Muse 公钥主体恰好出现一次。
5. 幂等初始化第 2 次：相同环境，断言退出码为 0，输出包含 `已连接`、`保留现有连接`、`现有连接的实际加入方式未知`、`已存在` 和当前模式的 `长期加入` / `临时加入`。
6. 再次执行状态断言，确认 Muse 公钥仍只出现一次。
7. 真实聊天测试（long job）：以交互模式（不设置 `AIQS_NONINTERACTIVE`）运行，通过 `AIQS_CHAT_INPUT_FILE` 注入 UTF-8 会话（中文提问、暗号回忆、`/steps`、`/exit`）。完整输出写入 `chat-transcript.txt` 并作为 `chat-transcript` artifact 上传；断言第 2 轮助手回复包含 `BLUEWHALE42`、中文界面字符串存在、无 `聊天错误`、无替换字符或常见乱码序列、不包含任何密钥值。该步骤有 5 分钟超时保护。
8. `irm | iex` 字符串路径模拟（long job）：从检出文件读取字节，确认无 BOM，按 UTF-8 解码为字符串，经 `Parser.ParseInput` 解析后执行 `Invoke-Expression`，断言中文试运行输出和菜单提示存在。
9. 加入方式菜单测试（long job，dry-run）：通过 `AIQS_CHAT_INPUT_FILE` 分别输入 `2`、空行（回车）、3 次非法输入以及预设 `AIQS_JOIN_MODE=temp`，断言 `临时加入` / `长期加入` 结果、3 次非法后的中文默认提示，以及预设模式下跳过菜单。

仓库需配置 Secrets：`AIQS_API_KEY`（真实聊天）、`TS_AUTHKEY_LONG`（长期、非临时、可复用 CI 密钥）和 `TS_AUTHKEY`（临时/ephemeral、可复用 CI 密钥）。两个 job 使用不同主机名后缀（`long` / `temp`）以便清理。注意：long 模式的设备是非临时的，runner 结束后可能仍留在 tailnet 中，需要由维护者清理；temp 模式的设备为 ephemeral，离线后会自动退出。

CI 能验证：

- Windows PowerShell 5.1 解析与执行。
- `setup.ps1` 的纯 ASCII 无 BOM 源码与 `irm | iex` 字符串解析/执行路径。
- Tailscale 安装/版本、长期与临时两种 tailnet 连接、OpenSSH 服务、TCP 22、防火墙配置路径和公钥幂等性。
- 中文 UI 输出与加入方式菜单逻辑。
- 使用真实 `AIQS_API_KEY` 的多轮聊天（含暗号回忆）、`/steps` 输出、UTF-8 转录保存与 artifact 上传。

CI 不能验证：

- UAC 弹窗和提权交接的真实桌面体验。
- 宽终端下的分栏视觉布局、重绘流畅度、字体对 CJK 宽字符的最终渲染效果。
- `windows-latest` 是 Windows Server，而不是 Windows 11 桌面；本地化系统上的 UI/文本差异也不在 CI 覆盖范围内。

## 故障排查

### UAC 被拒绝或取消

脚本不会继续安装。重新运行一行命令，并在 UAC 弹窗中点击一次“是”。如果提升后的窗口仍提示不是管理员，请检查当前账户是否属于本地 Administrators 组以及终端是否受组织策略限制。

### Tailscale 授权密钥过期或无效

在 Tailscale 管理控制台创建与加入方式匹配的新授权密钥：长期加入使用非临时密钥并替换 `AIQS_TS_AUTHKEY_LONG`（或兼容的 `AIQS_TS_AUTHKEY`），临时加入使用 ephemeral 密钥并替换 `AIQS_TS_AUTHKEY_TEMP`。若机器已经连接，脚本不会要求重新认证，因此可以省略密钥。若缺失密钥，步骤详情会明确写出缺少哪个环境变量。

### OpenSSH 能力安装失败或要求重启

脚本会在 `Add-WindowsCapability` 失败时尝试一次 DISM 回退。若安装返回 `3010`/`1641` 或提示需要重启，请重启 Windows 后重新运行脚本；`sshd` 服务有时要重启后才出现。也可检查 Windows Update / 可选功能服务是否被组织策略禁用。

### `sshd` 或防火墙失败

确认 Windows Firewall 服务运行正常、`sshd` 服务存在且未被禁用，并以管理员重试。脚本会检查 `OpenSSH-Server-In-TCP` 的本地化/变体规则，并最终验证入站允许 TCP 22。

### 无法使用摘要中的账户登录

`administrators_authorized_keys` 只适用于 Administrators 组成员。请使用管理员账户连接（摘要中的用户名默认来自 `$env:USERNAME`，建议使用本地管理员账户）。普通用户需要单独的 `authorized_keys` 配置，本脚本不会为其写入。

### Tailscale MSI 下载或加入超时

检查代理、防火墙和 DNS 是否能访问 `pkgs.tailscale.com` 与 Tailscale 协调服务，或重启后重试。下载失败会自动重试 3 次；加入 tailnet 最多等待 90 秒，并在失败详情中显示脱敏后的最后状态/错误。

### 窄终端或被重定向

宽度不足 100、高度不足 24 或输入输出被重定向时会自动使用线性模式。正常交互使用 `Read-Host`（提示 `你`），标准输入被重定向时改用逐行读取并回显 `你: <输入>`；CI 使用 `AIQS_CHAT_INPUT_FILE` 测试钩子。若后台 runspace 无法创建，初始化会在聊天前同步执行并打印明确提示。

### 加入方式或主机名问题

若需要跳过菜单，设置 `AIQS_JOIN_MODE=long` 或 `AIQS_JOIN_MODE=temp`。若同一 tailnet 中需要区分测试设备，可设置 `AIQS_HOSTNAME_SUFFIX`；脚本会将其清理为 `[a-z0-9-]` 并追加到主机名。已连接时不会重新认证或切换方式，摘要和步骤详情会说明保留现有连接且其加入方式未知。

### 中文显示异常

脚本在启动时就会将控制台输出/输入编码设为 UTF-8（包括线性模式和重定向日志），并使用显示宽度计算 CJK 宽字符布局。若终端字体或旧版控制台仍不支持中文，请切换到支持中文的字体或 Windows Terminal；这属于终端限制，不影响聊天数据本身。`setup.ps1` 本身保持 ASCII-only 并在运行时解码中文，以避免 Windows PowerShell 5.1 中 BOM 导致 `irm | iex` 解析失败。
