& {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $utf8NoBom = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
    try {
        [Console]::InputEncoding = $utf8NoBom
        [Console]::OutputEncoding = $utf8NoBom
    } catch {
    }

    $apiKey = $null
    $defaultModelId = 'workbuddy/deepseek-v4.1-flash'
    $defaultDisplayName = 'DeepSeek V4.1 Flash (NewAPI)'
    $defaultBaseUrl = 'https://newapi.dapeng.uno/v1'
    $claudeBaseUrl = 'https://newapi.dapeng.uno'
    $chatCompletionsUrl = 'https://newapi.dapeng.uno/v1/chat/completions'
    $catalogUrl = 'https://raw.githubusercontent.com/agents-group/ai-quick-start/main/newapi-models.json'

    function Scrub-Secret {
        param(
            [AllowNull()][string]$Text,
            [AllowNull()][string]$Secret
        )

        if ($null -eq $Text) {
            return ''
        }
        if ([string]::IsNullOrEmpty($Secret)) {
            return $Text
        }
        if ($Text.IndexOf($Secret, [System.StringComparison]::Ordinal) -lt 0) {
            return $Text
        }

        $builder = New-Object System.Text.StringBuilder
        $position = 0
        while ($true) {
            $found = $Text.IndexOf($Secret, $position, [System.StringComparison]::Ordinal)
            if ($found -lt 0) {
                [void]$builder.Append($Text, $position, $Text.Length - $position)
                break
            }
            [void]$builder.Append($Text, $position, $found - $position)
            [void]$builder.Append('[redacted]')
            $position = $found + $Secret.Length
        }

        return $builder.ToString()
    }

    function Scrub-HistoryFile {
        param([AllowNull()][string]$KeyToScrub)

        try {
            if ($null -eq (Get-Command -Name Get-PSReadLineOption -ErrorAction SilentlyContinue)) {
                return
            }

            $historyPath = (Get-PSReadLineOption -ErrorAction Stop).HistorySavePath
            if ([string]::IsNullOrEmpty($historyPath)) {
                return
            }
            if (-not (Test-Path -LiteralPath $historyPath -PathType Leaf)) {
                return
            }

            $utf8 = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
            $text = [System.IO.File]::ReadAllText($historyPath, $utf8)
            $keptText = New-Object System.Text.StringBuilder
            $removed = $false
            $keyPresent = -not [string]::IsNullOrWhiteSpace($KeyToScrub)
            $carriageReturn = [char]13
            $lineFeed = [char]10
            $position = 0

            while ($position -lt $text.Length) {
                $lineEnd = $position
                while ($lineEnd -lt $text.Length -and $text[$lineEnd] -ne $carriageReturn -and $text[$lineEnd] -ne $lineFeed) {
                    $lineEnd++
                }

                $line = $text.Substring($position, $lineEnd - $position)
                $nextPosition = $lineEnd
                if ($nextPosition -lt $text.Length) {
                    if ($text[$nextPosition] -eq $carriageReturn) {
                        $nextPosition++
                        if ($nextPosition -lt $text.Length -and $text[$nextPosition] -eq $lineFeed) {
                            $nextPosition++
                        }
                    } elseif ($text[$nextPosition] -eq $lineFeed) {
                        $nextPosition++
                    }
                }

                $containsKey = $false
                if ($keyPresent -and $line.IndexOf($KeyToScrub, [System.StringComparison]::Ordinal) -ge 0) {
                    $containsKey = $true
                }

                if ($containsKey -or $line.IndexOf('ai-quick-start', [System.StringComparison]::Ordinal) -ge 0) {
                    $removed = $true
                } else {
                    [void]$keptText.Append($text.Substring($position, $nextPosition - $position))
                }

                $position = $nextPosition
            }

            if ($removed) {
                [System.IO.File]::WriteAllText($historyPath, $keptText.ToString(), $utf8)
            }
        } catch {
        }
    }

    function Limit-Text {
        param(
            [AllowNull()][string]$Text,
            [int]$MaxLength
        )

        if ($null -eq $Text) {
            return ''
        }
        if ($Text.Length -le $MaxLength) {
            return $Text
        }
        return $Text.Substring(0, $MaxLength) + '...[truncated]'
    }

    function Get-OutputPreview {
        param(
            [AllowNull()][string]$Text,
            [int]$MaxLines = 20
        )

        if ($null -eq $Text -or $Text.Length -eq 0) {
            return '(no output)'
        }

        $lines = [regex]::Split($Text, "\r\n|\n|\r")
        $previewLines = New-Object System.Collections.ArrayList
        $lineCount = [Math]::Min($MaxLines, $lines.Length)
        for ($index = 0; $index -lt $lineCount; $index++) {
            [void]$previewLines.Add($lines[$index])
        }

        $preview = ($previewLines.ToArray()) -join [Environment]::NewLine
        if ($preview.Length -gt 4000) {
            return $preview.Substring(0, 4000) + [Environment]::NewLine + '...[preview truncated]'
        }
        if ($lines.Length -gt $MaxLines) {
            $preview += [Environment]::NewLine + '...[preview truncated]'
        }
        return $preview
    }

    function Format-ToolResult {
        param(
            [AllowNull()][string]$StatusLine,
            [int]$ExitCode,
            [AllowNull()][string]$OutputText,
            [int]$MaxChars = 8000
        )

        if ($null -eq $OutputText) {
            $OutputText = ''
        }

        $resultText = ''
        if (-not [string]::IsNullOrWhiteSpace($StatusLine)) {
            $resultText += $StatusLine + "`n"
        }
        $resultText += 'Exit code: ' + $ExitCode + "`nOutput:`n" + $OutputText

        if ($resultText.Length -gt $MaxChars) {
            return $resultText.Substring(0, $MaxChars) + "`n...[result truncated to " + $MaxChars + ' characters]'
        }
        return $resultText
    }

    function Read-InputLine {
        param([string]$Prompt)

        if ([Console]::IsInputRedirected) {
            $line = [Console]::In.ReadLine()
            if ($null -eq $line) {
                return $null
            }
            return $line
        }
        return Read-Host $Prompt
    }

    function Read-YesNo {
        param([string]$Prompt)

        $fullPrompt = $Prompt + ' [y/N]'
        if ([Console]::IsInputRedirected) {
            Write-Host $fullPrompt
            $answer = [Console]::In.ReadLine()
        } else {
            $answer = Read-Host $fullPrompt
        }

        if ($null -eq $answer) {
            return $false
        }
        return ($answer.Trim() -ieq 'y')
    }

    function Read-ToolConfirmation {
        $prompt = 'Run this command? [y/N/a]'
        if ([Console]::IsInputRedirected) {
            Write-Host $prompt
            $answer = [Console]::In.ReadLine()
        } else {
            $answer = Read-Host $prompt
        }

        if ($null -eq $answer) {
            return 'n'
        }
        $trimmed = $answer.Trim()
        if ($trimmed -ieq 'y') {
            return 'y'
        }
        if ($trimmed -ieq 'a') {
            return 'a'
        }
        return 'n'
    }

    function Show-CommandList {
        Write-Host 'Commands:'
        Write-Host '  /exit, /quit     - End the chat'
        Write-Host '  /clear           - Clear conversation history'
        Write-Host '  /model           - Show the current model'
        Write-Host '  /model <name>    - Switch the model'
        Write-Host '  /tools           - Show tool state'
        Write-Host '  /tools on|off    - Enable or disable run_powershell'
        Write-Host '  /setup           - Detect agent tools and write API config'
        Write-Host '  /help            - Show this help'
        Write-Host ''
        Write-Host 'Tool commands ask: Run this command? [y/N/a]'
        Write-Host '  y = run once, a = allow all commands for the rest of this session.'
        Write-Host '  Session allow-all is kept across /clear.'
    }

    function Convert-ToTomlEscapedString {
        param([AllowNull()][string]$Value)

        if ($null -eq $Value) {
            return ''
        }

        $escaped = $Value.Replace('\', '\\')
        $escaped = $escaped.Replace('"', '\"')
        $escaped = $escaped.Replace("`r", '\r')
        $escaped = $escaped.Replace("`n", '\n')
        $escaped = $escaped.Replace("`t", '\t')
        return $escaped
    }

    function Build-CodexConfigText {
        param(
            [bool]$IncludeCatalog,
            [AllowNull()][string]$KeyValue
        )

        $escapedKey = Convert-ToTomlEscapedString -Value $KeyValue
        $lines = New-Object System.Collections.ArrayList
        [void]$lines.Add('model = "workbuddy/deepseek-v4.1-flash"')
        [void]$lines.Add('model_provider = "newapi"')
        if ($IncludeCatalog) {
            [void]$lines.Add('model_catalog_json = "newapi-models.json"')
        }
        [void]$lines.Add('[model_providers.newapi]')
        [void]$lines.Add('name = "Dapeng NewAPI"')
        [void]$lines.Add('base_url = "https://newapi.dapeng.uno/v1"')
        [void]$lines.Add('wire_api = "responses"')
        [void]$lines.Add('requires_openai_auth = false')
        [void]$lines.Add('experimental_bearer_token = "' + $escapedKey + '"')

        return (($lines.ToArray()) -join "`r`n") + "`r`n"
    }

    function Invoke-PowerShellToolCommand {
        param(
            [string]$CommandText,
            [int]$TimeoutSeconds,
            [AllowNull()][string]$KeyToScrub,
            [System.Text.Encoding]$Utf8
        )

        if ($TimeoutSeconds -lt 5) {
            $TimeoutSeconds = 5
        }
        if ($TimeoutSeconds -gt 600) {
            $TimeoutSeconds = 600
        }

        $childPowerShell = 'powershell.exe'
        if (-not [string]::IsNullOrWhiteSpace($PSHOME)) {
            $candidate = Join-Path $PSHOME 'powershell.exe'
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                $childPowerShell = $candidate
            }
        }

        $encodedCommand = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($CommandText))

        $startInfo = New-Object System.Diagnostics.ProcessStartInfo
        $startInfo.FileName = $childPowerShell
        $startInfo.Arguments = '-NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand ' + $encodedCommand
        $startInfo.UseShellExecute = $false
        $startInfo.CreateNoWindow = $true
        $startInfo.RedirectStandardOutput = $true
        $startInfo.RedirectStandardError = $true
        try {
            $startInfo.StandardOutputEncoding = $Utf8
            $startInfo.StandardErrorEncoding = $Utf8
        } catch {
        }
        try {
            [void]$startInfo.EnvironmentVariables.Remove('AIQS_API_KEY')
        } catch {
        }

        $process = New-Object System.Diagnostics.Process
        $process.StartInfo = $startInfo
        $timedOut = $false
        $exitCode = -1
        $stdoutText = ''
        $stderrText = ''

        try {
            if (-not $process.Start()) {
                throw 'PowerShell process could not be started.'
            }

            $stdoutTask = $process.StandardOutput.ReadToEndAsync()
            $stderrTask = $process.StandardError.ReadToEndAsync()

            $completed = $process.WaitForExit($TimeoutSeconds * 1000)
            if (-not $completed) {
                $timedOut = $true
                try {
                    & taskkill.exe /PID $process.Id /T /F 2>&1 | Out-Null
                } catch {
                }
                try {
                    if (-not $process.HasExited) {
                        $process.Kill()
                    }
                } catch {
                }
                try {
                    [void]$process.WaitForExit(5000)
                } catch {
                }
            }

            try {
                if ($stdoutTask.Wait(5000)) {
                    $stdoutText = $stdoutTask.Result
                }
            } catch {
            }
            try {
                if ($stderrTask.Wait(5000)) {
                    $stderrText = $stderrTask.Result
                }
            } catch {
            }

            try {
                $exitCode = [int]$process.ExitCode
            } catch {
                $exitCode = -1
            }
        } catch {
            $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToScrub
            $stderrText = 'Failed to start PowerShell: ' + $safeMessage
            $exitCode = -1
        } finally {
            if ($null -ne $process) {
                try {
                    if (-not $process.HasExited) {
                        $process.Kill()
                    }
                } catch {
                }
                try {
                    $process.Dispose()
                } catch {
                }
            }
        }

        $stdoutText = Scrub-Secret -Text $stdoutText -Secret $KeyToScrub
        $stderrText = Scrub-Secret -Text $stderrText -Secret $KeyToScrub
        $combinedOutput = $stdoutText
        if (-not [string]::IsNullOrEmpty($stderrText)) {
            if ($combinedOutput.Length -gt 0 -and -not $combinedOutput.EndsWith("`n")) {
                $combinedOutput += "`n"
            }
            $combinedOutput += $stderrText
        }

        return @{
            ExitCode = $exitCode
            Output = $combinedOutput
            TimedOut = $timedOut
            TimeoutSeconds = $TimeoutSeconds
        }
    }

    function Invoke-ChatCompletionRound {
        param(
            [string]$BaseUrl,
            [string]$ModelName,
            [AllowNull()][string]$KeyToScrub,
            [System.Collections.ArrayList]$Conversation,
            [bool]$ToolsEnabled,
            [object[]]$ToolDefinitions,
            [System.Text.Encoding]$Utf8
        )

        $response = $null
        $reader = $null
        $assistantReply = New-Object System.Text.StringBuilder
        $pendingPrint = ''
        $printedAnyContent = $false
        $toolCallsByIndex = @{}
        $finishReason = ''

        try {
            $requestMessages = New-Object System.Collections.ArrayList
            foreach ($entry in $Conversation) {
                $messageObject = [ordered]@{}
                $messageObject['role'] = [string]$entry['role']
                if ($null -ne $entry['content']) {
                    $messageObject['content'] = [string]$entry['content']
                } else {
                    $messageObject['content'] = $null
                }
                if ($null -ne $entry['tool_calls']) {
                    $messageObject['tool_calls'] = [object[]]$entry['tool_calls']
                }
                if ($null -ne $entry['tool_call_id']) {
                    $messageObject['tool_call_id'] = [string]$entry['tool_call_id']
                }
                [void]$requestMessages.Add($messageObject)
            }

            $requestMessageArray = [object[]]$requestMessages.ToArray()
            $requestBody = [ordered]@{
                model = $ModelName
                messages = $requestMessageArray
                stream = $true
            }
            if ($ToolsEnabled) {
                $requestBody['tools'] = [object[]]$ToolDefinitions
            }

            $jsonBody = ConvertTo-Json -InputObject $requestBody -Depth 12 -Compress
            $bodyBytes = $Utf8.GetBytes($jsonBody)

            $endpoint = $BaseUrl.TrimEnd('/') + '/chat/completions'
            [System.Net.HttpWebRequest]$request = [System.Net.WebRequest]::Create($endpoint)
            $request.Method = 'POST'
            $request.ContentType = 'application/json; charset=utf-8'
            $request.Headers.Add('Authorization', 'Bearer ' + $KeyToScrub)
            $request.Timeout = 120000
            $request.ReadWriteTimeout = 120000
            $request.ContentLength = $bodyBytes.Length

            $requestStream = $null
            try {
                $requestStream = $request.GetRequestStream()
                $requestStream.Write($bodyBytes, 0, $bodyBytes.Length)
            } finally {
                if ($null -ne $requestStream) {
                    try {
                        $requestStream.Close()
                    } catch {
                    }
                }
            }

            $response = $request.GetResponse()
            $responseStream = $response.GetResponseStream()
            $reader = New-Object -TypeName System.IO.StreamReader -ArgumentList @($responseStream, $Utf8)

            while ($true) {
                $responseLine = $reader.ReadLine()
                if ($null -eq $responseLine) {
                    break
                }

                $trimmedLine = $responseLine.Trim()
                if ($trimmedLine.Length -eq 0) {
                    continue
                }
                if (-not $trimmedLine.StartsWith('data:', [System.StringComparison]::Ordinal)) {
                    continue
                }

                $data = $trimmedLine.Substring(5).Trim()
                if ($data.Length -eq 0) {
                    continue
                }
                if ($data -ceq '[DONE]') {
                    break
                }

                $eventData = $null
                try {
                    $eventData = ConvertFrom-Json -InputObject $data -ErrorAction Stop
                } catch {
                    continue
                }

                if ($null -eq $eventData -or $null -eq $eventData.choices) {
                    continue
                }
                $choices = @($eventData.choices)
                if ($choices.Count -eq 0 -or $null -eq $choices[0]) {
                    continue
                }

                $choice = $choices[0]
                if ($null -ne $choice.finish_reason) {
                    $candidateFinish = [string]$choice.finish_reason
                    if ($candidateFinish.Length -gt 0) {
                        $finishReason = $candidateFinish
                    }
                }

                $delta = $choice.delta
                if ($null -eq $delta) {
                    continue
                }

                if ($null -ne $delta.content) {
                    $contentText = [string]$delta.content
                    if ($contentText.Length -gt 0) {
                        [void]$assistantReply.Append($contentText)
                        $pendingPrint += $contentText

                        $withhold = 0
                        if (-not [string]::IsNullOrEmpty($KeyToScrub)) {
                            $maxCheck = [Math]::Min($KeyToScrub.Length - 1, $pendingPrint.Length)
                            for ($checkLength = $maxCheck; $checkLength -ge 1; $checkLength--) {
                                if ($pendingPrint.EndsWith($KeyToScrub.Substring(0, $checkLength), [System.StringComparison]::Ordinal)) {
                                    $withhold = $checkLength
                                    break
                                }
                            }
                        }

                        $readyLength = $pendingPrint.Length - $withhold
                        if ($readyLength -gt 0) {
                            $readyText = Scrub-Secret -Text $pendingPrint.Substring(0, $readyLength) -Secret $KeyToScrub
                            if ($readyText.Length -gt 0) {
                                Write-Host -NoNewline $readyText
                                $printedAnyContent = $true
                            }
                            $pendingPrint = $pendingPrint.Substring($readyLength)
                        }
                    }
                }

                if ($null -ne $delta.tool_calls) {
                    $positionIndex = 0
                    foreach ($toolCallDelta in @($delta.tool_calls)) {
                        if ($null -eq $toolCallDelta) {
                            continue
                        }

                        $callIndex = $positionIndex
                        if ($null -ne $toolCallDelta.index) {
                            $callIndex = [int]$toolCallDelta.index
                        }
                        $positionIndex++

                        $indexKey = [string]$callIndex
                        if (-not $toolCallsByIndex.ContainsKey($indexKey)) {
                            $toolCallsByIndex[$indexKey] = @{
                                index = $callIndex
                                id = (New-Object System.Text.StringBuilder)
                                name = (New-Object System.Text.StringBuilder)
                                arguments = (New-Object System.Text.StringBuilder)
                            }
                        }

                        $accumulator = $toolCallsByIndex[$indexKey]
                        if ($null -ne $toolCallDelta.id) {
                            $idFragment = [string]$toolCallDelta.id
                            if ($idFragment.Length -gt 0) {
                                $idBuilder = $accumulator['id']
                                $currentId = $idBuilder.ToString()
                                if ($currentId.Length -eq 0 -or $currentId -ne $idFragment) {
                                    [void]$idBuilder.Append($idFragment)
                                }
                            }
                        }

                        $functionDelta = $toolCallDelta.function
                        if ($null -ne $functionDelta) {
                            if ($null -ne $functionDelta.name) {
                                $nameFragment = [string]$functionDelta.name
                                if ($nameFragment.Length -gt 0) {
                                    $nameBuilder = $accumulator['name']
                                    $currentName = $nameBuilder.ToString()
                                    if ($currentName.Length -eq 0 -or $currentName -ne $nameFragment) {
                                        [void]$nameBuilder.Append($nameFragment)
                                    }
                                }
                            }

                            if ($null -ne $functionDelta.arguments) {
                                $argumentFragment = [string]$functionDelta.arguments
                                if ($argumentFragment.Length -gt 0) {
                                    $argumentsBuilder = $accumulator['arguments']
                                    [void]$argumentsBuilder.Append($argumentFragment)
                                }
                            }
                        }
                    }
                }
            }

            if ($pendingPrint.Length -gt 0) {
                $flushText = Scrub-Secret -Text $pendingPrint -Secret $KeyToScrub
                if ($flushText.Length -gt 0) {
                    Write-Host -NoNewline $flushText
                    $printedAnyContent = $true
                }
                $pendingPrint = ''
            }
            if ($assistantReply.Length -gt 0 -or $printedAnyContent) {
                Write-Host ''
            }

            $collectedToolCalls = New-Object System.Collections.ArrayList
            $sortedIndices = @($toolCallsByIndex.Keys | ForEach-Object { [int]$_ } | Sort-Object)
            foreach ($sortedIndex in $sortedIndices) {
                $accumulator = $toolCallsByIndex[[string]$sortedIndex]
                [void]$collectedToolCalls.Add(@{
                    Index = $sortedIndex
                    Id = $accumulator['id'].ToString()
                    Name = $accumulator['name'].ToString()
                    Arguments = $accumulator['arguments'].ToString()
                })
            }

            $collectedToolCallArray = [object[]]$collectedToolCalls.ToArray()
            return @{
                Success = $true
                AssistantText = (Scrub-Secret -Text $assistantReply.ToString() -Secret $KeyToScrub)
                ToolCalls = $collectedToolCallArray
                FinishReason = $finishReason
            }
        } catch {
            $caughtError = $_
            if ($pendingPrint.Length -gt 0) {
                $flushText = Scrub-Secret -Text $pendingPrint -Secret $KeyToScrub
                if ($flushText.Length -gt 0) {
                    Write-Host -NoNewline $flushText
                    $printedAnyContent = $true
                }
                $pendingPrint = ''
            }
            if ($assistantReply.Length -gt 0 -or $printedAnyContent) {
                Write-Host ''
            }

            $exception = $caughtError.Exception
            if ($exception -is [System.Net.WebException]) {
                $httpResponse = $exception.Response
                if ($null -ne $httpResponse) {
                    $statusCode = ''
                    $statusDescription = ''
                    $errorBody = ''
                    try {
                        $statusCode = [string]([int]$httpResponse.StatusCode)
                        $statusDescription = Scrub-Secret -Text ([string]$httpResponse.StatusDescription) -Secret $KeyToScrub
                    } catch {
                    }

                    $errorReader = $null
                    try {
                        $errorStream = $httpResponse.GetResponseStream()
                        if ($null -ne $errorStream) {
                            $errorReader = New-Object -TypeName System.IO.StreamReader -ArgumentList @($errorStream, $Utf8)
                            $errorBody = $errorReader.ReadToEnd()
                        }
                    } catch {
                    } finally {
                        if ($null -ne $errorReader) {
                            try {
                                $errorReader.Dispose()
                            } catch {
                            }
                        }
                        try {
                            $httpResponse.Close()
                        } catch {
                        }
                    }

                    $errorBody = Scrub-Secret -Text $errorBody -Secret $KeyToScrub
                    $errorBody = Limit-Text -Text $errorBody -MaxLength 2000
                    if ($errorBody.Length -gt 0) {
                        Write-Host ('HTTP error ' + $statusCode + ' ' + $statusDescription + ': ' + $errorBody) -ForegroundColor Red
                    } else {
                        Write-Host ('HTTP error ' + $statusCode + ' ' + $statusDescription) -ForegroundColor Red
                    }
                } else {
                    $safeMessage = Scrub-Secret -Text $exception.Message -Secret $KeyToScrub
                    Write-Host ('Network error: ' + $safeMessage) -ForegroundColor Red
                }
            } else {
                $safeMessage = Scrub-Secret -Text $exception.Message -Secret $KeyToScrub
                Write-Host ('Request error: ' + $safeMessage) -ForegroundColor Red
            }

            return @{
                Success = $false
                AssistantText = ''
                ToolCalls = @()
                FinishReason = ''
            }
        } finally {
            if ($null -ne $reader) {
                try {
                    $reader.Dispose()
                } catch {
                }
            }
            if ($null -ne $response) {
                try {
                    $response.Close()
                } catch {
                }
            }
        }
    }

    function Get-AiqsPaths {
        $homePath = [string]$env:USERPROFILE
        if ([string]::IsNullOrWhiteSpace($homePath)) {
            $homePath = [string]$HOME
        }
        if ([string]::IsNullOrWhiteSpace($homePath)) {
            $homePath = [Environment]::GetFolderPath('UserProfile')
        }
        if ([string]::IsNullOrWhiteSpace($homePath)) {
            return $null
        }

        $roamingPath = [string]$env:APPDATA
        if ([string]::IsNullOrWhiteSpace($roamingPath)) {
            $roamingPath = Join-Path (Join-Path $homePath 'AppData') 'Roaming'
        }

        $localPath = [string]$env:LOCALAPPDATA
        if ([string]::IsNullOrWhiteSpace($localPath)) {
            $localPath = Join-Path (Join-Path $homePath 'AppData') 'Local'
        }

        $codexDir = Join-Path $homePath '.codex'
        $workBuddyDir = Join-Path $homePath '.workbuddy'
        $codeBuddyDir = Join-Path $homePath '.codebuddy'
        $claudeDir = Join-Path $homePath '.claude'
        $openCodeDir = Join-Path (Join-Path $homePath '.config') 'opencode'

        return @{
            Home = $homePath
            Roaming = $roamingPath
            Local = $localPath
            CodexDir = $codexDir
            CodexConfig = (Join-Path $codexDir 'config.toml')
            CodexCatalog = (Join-Path $codexDir 'newapi-models.json')
            LocalCodexApp = (Join-Path (Join-Path (Join-Path $localPath 'Programs') 'OpenAI') 'Codex')
            WorkBuddyDir = $workBuddyDir
            WorkBuddyModels = (Join-Path $workBuddyDir 'models.json')
            AppDataWorkBuddy = (Join-Path $roamingPath 'WorkBuddy')
            CodeBuddyDir = $codeBuddyDir
            CodeBuddyModels = (Join-Path $codeBuddyDir 'models.json')
            CodeBuddySettings = (Join-Path $codeBuddyDir 'settings.json')
            ClaudeDir = $claudeDir
            ClaudeSettings = (Join-Path $claudeDir 'settings.json')
            OpenCodeDir = $openCodeDir
            OpenCodeConfig = (Join-Path $openCodeDir 'opencode.json')
        }
    }

    function Add-AgentToolEvidence {
        param(
            [System.Collections.ArrayList]$Evidence,
            [string]$Text
        )

        if (-not $Evidence.Contains($Text)) {
            [void]$Evidence.Add($Text)
        }
    }

    function Get-DetectedAgentTools {
        param([AllowNull()][hashtable]$Paths)

        $detected = New-Object System.Collections.ArrayList
        $appxPackages = @()
        $appxCommand = Get-Command -Name 'Get-AppxPackage' -ErrorAction SilentlyContinue
        if ($null -ne $appxCommand) {
            try {
                $appxPackages = @(Get-AppxPackage -ErrorAction SilentlyContinue)
            } catch {
                $appxPackages = @()
            }
        }

        $codexEvidence = New-Object System.Collections.ArrayList
        if ($null -ne (Get-Command -Name 'codex' -ErrorAction SilentlyContinue)) {
            Add-AgentToolEvidence -Evidence $codexEvidence -Text 'command: codex'
        }
        if ($null -ne $Paths -and (Test-Path -LiteralPath $Paths['CodexConfig'])) {
            Add-AgentToolEvidence -Evidence $codexEvidence -Text 'found: ~/.codex/config.toml'
        }
        if ($null -ne $Paths -and (Test-Path -LiteralPath $Paths['LocalCodexApp'])) {
            Add-AgentToolEvidence -Evidence $codexEvidence -Text 'found: %LOCALAPPDATA%\Programs\OpenAI\Codex'
        }
        foreach ($package in $appxPackages) {
            if ($null -eq $package) {
                continue
            }
            $packageName = [string]$package.Name
            $packageFamily = [string]$package.PackageFamilyName
            if ($packageName -match 'ChatGPT|Codex' -or $packageFamily -match 'ChatGPT|Codex') {
                $packageLabel = $packageName
                if ([string]::IsNullOrWhiteSpace($packageLabel)) {
                    $packageLabel = $packageFamily
                }
                Add-AgentToolEvidence -Evidence $codexEvidence -Text ('Appx package: ' + $packageLabel)
            }
        }
        if ($codexEvidence.Count -gt 0) {
            [void]$detected.Add(@{
                Id = 'codex'
                Name = 'Codex / ChatGPT desktop'
                Evidence = [string[]]$codexEvidence.ToArray()
            })
        }

        $workBuddyEvidence = New-Object System.Collections.ArrayList
        if ($null -ne $Paths -and (Test-Path -LiteralPath $Paths['WorkBuddyDir'])) {
            Add-AgentToolEvidence -Evidence $workBuddyEvidence -Text 'found: ~/.workbuddy'
        }
        if ($null -ne $Paths -and (Test-Path -LiteralPath $Paths['WorkBuddyModels'])) {
            Add-AgentToolEvidence -Evidence $workBuddyEvidence -Text 'found: ~/.workbuddy/models.json'
        }
        if ($null -ne $Paths -and (Test-Path -LiteralPath $Paths['AppDataWorkBuddy'])) {
            Add-AgentToolEvidence -Evidence $workBuddyEvidence -Text 'found: %APPDATA%\WorkBuddy'
        }
        if ($workBuddyEvidence.Count -gt 0) {
            [void]$detected.Add(@{
                Id = 'workbuddy'
                Name = 'WorkBuddy desktop'
                Evidence = [string[]]$workBuddyEvidence.ToArray()
            })
        }

        $codeBuddyEvidence = New-Object System.Collections.ArrayList
        if ($null -ne (Get-Command -Name 'codebuddy' -ErrorAction SilentlyContinue)) {
            Add-AgentToolEvidence -Evidence $codeBuddyEvidence -Text 'command: codebuddy'
        }
        if ($null -ne $Paths -and (Test-Path -LiteralPath $Paths['CodeBuddySettings'])) {
            Add-AgentToolEvidence -Evidence $codeBuddyEvidence -Text 'found: ~/.codebuddy/settings.json'
        }
        if ($codeBuddyEvidence.Count -gt 0) {
            [void]$detected.Add(@{
                Id = 'codebuddy'
                Name = 'CodeBuddy CLI'
                Evidence = [string[]]$codeBuddyEvidence.ToArray()
            })
        }

        $claudeEvidence = New-Object System.Collections.ArrayList
        if ($null -ne (Get-Command -Name 'claude' -ErrorAction SilentlyContinue)) {
            Add-AgentToolEvidence -Evidence $claudeEvidence -Text 'command: claude'
        }
        if ($null -ne $Paths -and (Test-Path -LiteralPath $Paths['ClaudeSettings'])) {
            Add-AgentToolEvidence -Evidence $claudeEvidence -Text 'found: ~/.claude/settings.json'
        }
        if ($claudeEvidence.Count -gt 0) {
            [void]$detected.Add(@{
                Id = 'claude'
                Name = 'Claude Code'
                Evidence = [string[]]$claudeEvidence.ToArray()
            })
        }

        $openCodeEvidence = New-Object System.Collections.ArrayList
        if ($null -ne (Get-Command -Name 'opencode' -ErrorAction SilentlyContinue)) {
            Add-AgentToolEvidence -Evidence $openCodeEvidence -Text 'command: opencode'
        }
        if ($null -ne $Paths -and (Test-Path -LiteralPath $Paths['OpenCodeConfig'])) {
            Add-AgentToolEvidence -Evidence $openCodeEvidence -Text 'found: ~/.config/opencode/opencode.json'
        }
        if ($openCodeEvidence.Count -gt 0) {
            [void]$detected.Add(@{
                Id = 'opencode'
                Name = 'OpenCode'
                Evidence = [string[]]$openCodeEvidence.ToArray()
            })
        }

        return $detected.ToArray()
    }

    function Test-JsonObjectValue {
        param([AllowNull()][object]$Value)

        if ($null -eq $Value) {
            return $false
        }
        return ($Value -is [System.Management.Automation.PSCustomObject])
    }

    function Test-JsonArrayValue {
        param([AllowNull()][object]$Value)

        if ($null -eq $Value) {
            return $false
        }
        return ($Value -is [System.Array])
    }

    function Get-JsonObjectProperty {
        param(
            [AllowNull()][object]$Object,
            [string]$Name
        )

        if (-not (Test-JsonObjectValue -Value $Object)) {
            return @{ Exists = $false; Value = $null }
        }
        $property = $Object.PSObject.Properties[$Name]
        if ($null -eq $property) {
            return @{ Exists = $false; Value = $null }
        }
        return @{ Exists = $true; Value = $property.Value }
    }

    function Set-JsonObjectProperty {
        param(
            [object]$Object,
            [string]$Name,
            [AllowNull()][object]$Value
        )

        $property = $Object.PSObject.Properties[$Name]
        if ($null -ne $property) {
            $property.Value = $Value
        } else {
            Add-Member -InputObject $Object -NotePropertyName $Name -NotePropertyValue $Value
        }
    }

    function ConvertFrom-JsonText {
        param([AllowNull()][string]$JsonText)

        try {
            $wrappedText = '{"__aiqs_value__":' + $JsonText + '}'
            $wrapper = ConvertFrom-Json -InputObject $wrappedText -ErrorAction Stop
            return @{
                Ok = $true
                Value = $wrapper.__aiqs_value__
                Error = ''
            }
        } catch {
            return @{
                Ok = $false
                Value = $null
                Error = $_.Exception.Message
            }
        }
    }

    function Read-JsonFileValue {
        param(
            [string]$Path,
            [System.Text.Encoding]$Utf8
        )

        try {
            $text = [System.IO.File]::ReadAllText($Path, $Utf8)
            if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) {
                $text = $text.Substring(1)
            }
            return ConvertFrom-JsonText -JsonText $text
        } catch {
            return @{
                Ok = $false
                Value = $null
                Error = $_.Exception.Message
            }
        }
    }

    function Format-CompactJson {
        param([AllowNull()][string]$JsonText)

        if ($null -eq $JsonText) {
            return ''
        }

        $builder = New-Object System.Text.StringBuilder
        $indentLevel = 0
        $inString = $false
        $escaping = $false

        for ($index = 0; $index -lt $JsonText.Length; $index++) {
            $character = $JsonText[$index]

            if ($inString) {
                [void]$builder.Append($character)
                if ($escaping) {
                    $escaping = $false
                } elseif ($character -eq '\') {
                    $escaping = $true
                } elseif ($character -eq '"') {
                    $inString = $false
                }
                continue
            }

            if ($character -eq '"') {
                $inString = $true
                [void]$builder.Append($character)
                continue
            }

            if ([char]::IsWhiteSpace($character)) {
                continue
            }

            if ($character -eq '{' -or $character -eq '[') {
                [void]$builder.Append($character)
                $isEmptyPair = $false
                if ($index + 1 -lt $JsonText.Length) {
                    $nextCharacter = $JsonText[$index + 1]
                    if (($character -eq '{' -and $nextCharacter -eq '}') -or ($character -eq '[' -and $nextCharacter -eq ']')) {
                        $isEmptyPair = $true
                    }
                }
                if (-not $isEmptyPair) {
                    $indentLevel++
                    [void]$builder.Append([Environment]::NewLine)
                    [void]$builder.Append((' ' * ($indentLevel * 2)))
                }
                continue
            }

            if ($character -eq '}' -or $character -eq ']') {
                $isEmptyPair = $false
                if ($index -gt 0) {
                    $previousCharacter = $JsonText[$index - 1]
                    if (($character -eq '}' -and $previousCharacter -eq '{') -or ($character -eq ']' -and $previousCharacter -eq '[')) {
                        $isEmptyPair = $true
                    }
                }
                if (-not $isEmptyPair) {
                    if ($indentLevel -gt 0) {
                        $indentLevel--
                    }
                    [void]$builder.Append([Environment]::NewLine)
                    [void]$builder.Append((' ' * ($indentLevel * 2)))
                }
                [void]$builder.Append($character)
                continue
            }

            if ($character -eq ',') {
                [void]$builder.Append($character)
                [void]$builder.Append([Environment]::NewLine)
                [void]$builder.Append((' ' * ($indentLevel * 2)))
                continue
            }

            if ($character -eq ':') {
                [void]$builder.Append(': ')
                continue
            }

            [void]$builder.Append($character)
        }

        return $builder.ToString()
    }

    function ConvertTo-PrettyJson {
        param(
            [AllowNull()][object]$Value,
            [int]$Depth = 20
        )

        $wrapper = [ordered]@{}
        $wrapper['__aiqs_value__'] = $Value
        $compact = ConvertTo-Json -InputObject $wrapper -Depth $Depth -Compress

        $valueJson = $compact
        $colonIndex = $compact.IndexOf(':')
        if ($colonIndex -ge 0 -and $compact.EndsWith('}', [System.StringComparison]::Ordinal)) {
            $valueLength = $compact.Length - $colonIndex - 2
            if ($valueLength -ge 0) {
                $valueJson = $compact.Substring($colonIndex + 1, $valueLength).Trim()
            }
        }

        return Format-CompactJson -JsonText $valueJson
    }

    function Get-AiqsBackupPath {
        param([string]$TargetPath)

        $timestamp = Get-Date
        while ($true) {
            $candidate = $TargetPath + '.bak-aiqs-' + $timestamp.ToString('yyyyMMddHHmmss')
            if (-not (Test-Path -LiteralPath $candidate)) {
                return $candidate
            }
            $timestamp = $timestamp.AddSeconds(1)
        }
    }

    function Copy-AiqsBackup {
        param([string]$TargetPath)

        $backupPath = Get-AiqsBackupPath -TargetPath $TargetPath
        Copy-Item -LiteralPath $TargetPath -Destination $backupPath -Force -ErrorAction Stop | Out-Null
        return [System.IO.Path]::GetFileName($backupPath)
    }

    function Get-AgentToolConfigureSummary {
        param(
            [string]$ToolId,
            [AllowNull()][hashtable]$Paths
        )

        if ($null -eq $Paths) {
            return 'Target paths are unavailable because no user profile directory could be resolved.'
        }

        switch ($ToolId) {
            'codex' {
                return 'Replace ' + $Paths['CodexConfig'] + ' wholesale with model "' + $defaultModelId +
                    '", provider "newapi", base URL ' + $defaultBaseUrl +
                    ', wire_api "responses", requires_openai_auth=false, and the API key as experimental_bearer_token. ' +
                    'Download the model catalog to ' + $Paths['CodexCatalog'] +
                    ' and set model_catalog_json when the download succeeds; omit that line on failure. Existing target files are backed up first.'
            }
            'workbuddy' {
                return 'Upsert model id "' + $defaultModelId + '" (name "' + $defaultDisplayName +
                    '") in the top-level array at ' + $Paths['WorkBuddyModels'] + ' with URL ' + $chatCompletionsUrl +
                    ', the API key, tool-call and reasoning support, 128000 input tokens, and useCustomProtocol=false, preserving all other entries. Existing target files are backed up first.'
            }
            'codebuddy' {
                return 'Upsert model id "' + $defaultModelId + '" in ' + $Paths['CodeBuddyModels'] +
                    ' while preserving other model entries; append the id to a non-empty availableModels array if missing. ' +
                    'Set the top-level default "model" in ' + $Paths['CodeBuddySettings'] + ' to "' + $defaultModelId +
                    '" while preserving all other fields. Existing target files are backed up first.'
            }
            'claude' {
                return 'Set env.ANTHROPIC_BASE_URL=' + $claudeBaseUrl +
                    ', env.ANTHROPIC_AUTH_TOKEN to the API key, and both env.ANTHROPIC_MODEL and env.ANTHROPIC_SMALL_FAST_MODEL to "' +
                    $defaultModelId + '" in ' + $Paths['ClaudeSettings'] +
                    ', preserving all other fields and env keys. Existing target files are backed up first.'
            }
            'opencode' {
                return 'Set provider.newapi (npm @ai-sdk/openai-compatible, name NewAPI, options.baseURL ' + $defaultBaseUrl +
                    ', options.apiKey) and provider.newapi.models."' + $defaultModelId + '".name to "' + $defaultDisplayName +
                    '", then set the top-level default model to "newapi/' + $defaultModelId + '" in ' + $Paths['OpenCodeConfig'] +
                    ', preserving other providers and models. Existing target files are backed up first.'
            }
            default {
                return 'No configuration summary is defined for this tool.'
            }
        }
    }

    function New-WorkBuddyModelEntry {
        param([string]$KeyValue)

        return [pscustomobject][ordered]@{
            id = $defaultModelId
            name = $defaultDisplayName
            url = $chatCompletionsUrl
            apiKey = $KeyValue
            supportsToolCall = $true
            supportsReasoning = $true
            maxInputTokens = 128000
            useCustomProtocol = $false
        }
    }

    function New-CodeBuddyModelEntry {
        param([string]$KeyValue)

        return [pscustomobject][ordered]@{
            id = $defaultModelId
            name = $defaultDisplayName
            vendor = 'NewAPI'
            apiKey = $KeyValue
            maxInputTokens = 128000
            maxOutputTokens = 8192
            url = $chatCompletionsUrl
            supportsToolCall = $true
            supportsImages = $false
            supportsReasoning = $true
        }
    }

    function Configure-CodexTool {
        param(
            [AllowNull()][hashtable]$Paths,
            [string]$KeyToStore,
            [bool]$DryRun,
            [bool]$SkipConfirmation,
            [System.Text.Encoding]$Utf8
        )

        if ($null -eq $Paths) {
            $message = 'Configuration failed: user profile path is not available.'
            Write-Host $message -ForegroundColor Red
            return $message
        }

        $codexDir = [string]$Paths['CodexDir']
        $configPath = [string]$Paths['CodexConfig']
        $catalogPath = [string]$Paths['CodexCatalog']
        $summary = Get-AgentToolConfigureSummary -ToolId 'codex' -Paths $Paths
        $configExists = Test-Path -LiteralPath $configPath -PathType Leaf
        $catalogExists = Test-Path -LiteralPath $catalogPath -PathType Leaf

        Write-Host ''
        Write-Host 'Configuring Codex / ChatGPT desktop...' -ForegroundColor Cyan
        Write-Host ('Targets: ' + $configPath + ', ' + $catalogPath)
        Write-Host ('Changes: ' + $summary)

        if (-not $SkipConfirmation) {
            if (-not (Read-YesNo -Prompt 'Write these changes?')) {
                Write-Host 'Configuration cancelled. No changes were made.'
                return $null
            }
        }

        if ($DryRun) {
            Write-Host '[dry-run] No files, backups, or downloads will be made.'
            if (-not (Test-Path -LiteralPath $codexDir -PathType Container)) {
                Write-Host ('[dry-run] Would create directory: ' + $codexDir)
            }
            if ($configExists) {
                $backupName = [System.IO.Path]::GetFileName((Get-AiqsBackupPath -TargetPath $configPath))
                Write-Host ('[dry-run] Would back up existing config to: ' + $backupName)
            } else {
                Write-Host '[dry-run] No existing config.toml would need a backup.'
            }
            if ($catalogExists) {
                $catalogBackupName = [System.IO.Path]::GetFileName((Get-AiqsBackupPath -TargetPath $catalogPath))
                Write-Host ('[dry-run] Would back up existing model catalog to: ' + $catalogBackupName)
            }
            Write-Host ('[dry-run] Would download: ' + $catalogUrl)
            Write-Host ('[dry-run] Destination: ' + $catalogPath)
            $redactedConfig = Build-CodexConfigText -IncludeCatalog $true -KeyValue '[redacted]'
            Write-Host ('[dry-run] Would write ' + $configPath + ' (UTF-8 without BOM):')
            Write-Host $redactedConfig
            Write-Host '[dry-run] If the catalog download failed, the model_catalog_json line would be omitted.'
            Write-Host '[dry-run] Reload: fully restart the ChatGPT desktop app or start a new Codex CLI session.'
            return 'Dry run: Codex / ChatGPT desktop would replace config.toml and download the model catalog (no changes made).'
        }

        $configBackupName = $null
        $catalogBackupName = $null
        try {
            if (-not (Test-Path -LiteralPath $codexDir -PathType Container)) {
                New-Item -ItemType Directory -Path $codexDir -Force -ErrorAction Stop | Out-Null
                Write-Host ('Created directory: ' + $codexDir)
            }
            if ($configExists) {
                $configBackupName = Copy-AiqsBackup -TargetPath $configPath
                Write-Host ('Backup: ' + $configBackupName)
            }
            if ($catalogExists) {
                $catalogBackupName = Copy-AiqsBackup -TargetPath $catalogPath
                Write-Host ('Backup: ' + $catalogBackupName)
            }
        } catch {
            $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
            Write-Host ('Config directory or backup failed: ' + $safeMessage) -ForegroundColor Red
            return ('Configuration failed: Codex / ChatGPT desktop directory or backup failed: ' + $safeMessage)
        }

        $catalogExistedBefore = Test-Path -LiteralPath $catalogPath -PathType Leaf
        $catalogDownloaded = $false
        Write-Host 'Downloading model catalog...'
        try {
            Invoke-WebRequest -Uri $catalogUrl -UseBasicParsing -OutFile $catalogPath -TimeoutSec 30 -ErrorAction Stop | Out-Null
            $catalogDownloaded = $true
            Write-Host ('Model catalog downloaded to: ' + $catalogPath)
        } catch {
            $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
            Write-Host ('Model catalog download failed: ' + $safeMessage) -ForegroundColor Yellow
            if (-not $catalogExistedBefore -and (Test-Path -LiteralPath $catalogPath -PathType Leaf)) {
                try {
                    Remove-Item -LiteralPath $catalogPath -Force -ErrorAction SilentlyContinue
                } catch {
                }
            }
            Write-Host 'Continuing without model_catalog_json.'
        }

        try {
            $configText = Build-CodexConfigText -IncludeCatalog $catalogDownloaded -KeyValue $KeyToStore
            [System.IO.File]::WriteAllText($configPath, $configText, $Utf8)
            Write-Host ('Wrote config: ' + $configPath)
        } catch {
            $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
            Write-Host ('Config write failed: ' + $safeMessage) -ForegroundColor Red
            return ('Configuration failed: Codex / ChatGPT desktop config write failed: ' + $safeMessage)
        }

        Write-Host 'Reload: fully restart the ChatGPT desktop app or start a new Codex CLI session.'
        Write-Host 'The API key is stored in the Codex config file.'

        $summaryParts = New-Object System.Collections.ArrayList
        [void]$summaryParts.Add('Configured Codex / ChatGPT desktop: wrote ' + $configPath + '.')
        if ($null -ne $configBackupName) {
            [void]$summaryParts.Add('Backup: ' + $configBackupName + '.')
        }
        if ($null -ne $catalogBackupName) {
            [void]$summaryParts.Add('Catalog backup: ' + $catalogBackupName + '.')
        }
        if ($catalogDownloaded) {
            [void]$summaryParts.Add('Downloaded the model catalog and included model_catalog_json.')
        } else {
            [void]$summaryParts.Add('Model catalog download failed; model_catalog_json was omitted.')
        }
        [void]$summaryParts.Add('Reload: fully restart the ChatGPT desktop app or start a new Codex CLI session.')
        return ($summaryParts.ToArray() -join ' ')
    }

    function Configure-WorkBuddyTool {
        param(
            [AllowNull()][hashtable]$Paths,
            [string]$KeyToStore,
            [bool]$DryRun,
            [bool]$SkipConfirmation,
            [System.Text.Encoding]$Utf8
        )

        if ($null -eq $Paths) {
            $message = 'Configuration failed: user profile path is not available.'
            Write-Host $message -ForegroundColor Red
            return $message
        }

        $workBuddyDir = [string]$Paths['WorkBuddyDir']
        $targetPath = [string]$Paths['WorkBuddyModels']
        $summary = Get-AgentToolConfigureSummary -ToolId 'workbuddy' -Paths $Paths
        $fileExists = Test-Path -LiteralPath $targetPath -PathType Leaf

        Write-Host ''
        Write-Host 'Configuring WorkBuddy desktop...' -ForegroundColor Cyan
        Write-Host ('Target: ' + $targetPath)
        Write-Host ('Changes: ' + $summary)

        $modelsList = New-Object System.Collections.ArrayList
        if ($fileExists) {
            $rawText = ''
            try {
                $rawText = [System.IO.File]::ReadAllText($targetPath, $Utf8)
                if ($rawText.Length -gt 0 -and $rawText[0] -eq [char]0xFEFF) {
                    $rawText = $rawText.Substring(1)
                }
            } catch {
                $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
                Write-Host ('Could not read ' + $targetPath + ': ' + $safeMessage) -ForegroundColor Red
                return ('WorkBuddy desktop was not configured: could not read ' + $targetPath + ': ' + $safeMessage)
            }

            if (-not [string]::IsNullOrWhiteSpace($rawText)) {
                $parsed = ConvertFrom-JsonText -JsonText $rawText
                if (-not $parsed['Ok']) {
                    $safeMessage = Scrub-Secret -Text ([string]$parsed['Error']) -Secret $KeyToStore
                    Write-Host ('Invalid JSON in ' + $targetPath + ': ' + $safeMessage) -ForegroundColor Red
                    return ('WorkBuddy desktop was not configured: invalid JSON in ' + $targetPath + ': ' + $safeMessage)
                }
                $parsedValue = $parsed['Value']
                if (-not (Test-JsonArrayValue -Value $parsedValue)) {
                    $message = 'Expected a top-level JSON array in ' + $targetPath + '.'
                    Write-Host $message -ForegroundColor Red
                    return ('WorkBuddy desktop was not configured: ' + $message)
                }
                foreach ($item in @($parsedValue)) {
                    [void]$modelsList.Add($item)
                }
            }
        }

        $entryKey = $KeyToStore
        if ($DryRun) {
            $entryKey = '[redacted]'
        }
        $newEntry = New-WorkBuddyModelEntry -KeyValue $entryKey
        $mergedList = New-Object System.Collections.ArrayList
        $replaced = $false
        foreach ($item in $modelsList) {
            $itemId = $null
            if (Test-JsonObjectValue -Value $item) {
                $idResult = Get-JsonObjectProperty -Object $item -Name 'id'
                if ($idResult['Exists'] -and $null -ne $idResult['Value']) {
                    $itemId = [string]$idResult['Value']
                }
            }
            if ($null -ne $itemId -and $itemId -ceq $defaultModelId) {
                if (-not $replaced) {
                    [void]$mergedList.Add($newEntry)
                    $replaced = $true
                }
            } else {
                [void]$mergedList.Add($item)
            }
        }
        if (-not $replaced) {
            [void]$mergedList.Add($newEntry)
        }

        $mergedArray = [object[]]$mergedList.ToArray()
        $jsonText = (ConvertTo-PrettyJson -Value $mergedArray -Depth 20) + [Environment]::NewLine

        if (-not $SkipConfirmation) {
            if (-not (Read-YesNo -Prompt 'Write these changes?')) {
                Write-Host 'Configuration cancelled. No changes were made.'
                return $null
            }
        }

        if ($DryRun) {
            Write-Host '[dry-run] No files or backups will be made.'
            if (-not (Test-Path -LiteralPath $workBuddyDir -PathType Container)) {
                Write-Host ('[dry-run] Would create directory: ' + $workBuddyDir)
            }
            if ($fileExists) {
                $backupName = [System.IO.Path]::GetFileName((Get-AiqsBackupPath -TargetPath $targetPath))
                Write-Host ('[dry-run] Would back up existing file to: ' + $backupName)
            }
            $displayJsonText = Scrub-Secret -Text $jsonText -Secret $KeyToStore
            Write-Host ('[dry-run] Would write ' + $targetPath + ' (UTF-8 without BOM):')
            Write-Host $displayJsonText
            Write-Host '[dry-run] Reload: WorkBuddy desktop auto-reloads models.json (no restart needed).'
            return ('Dry run: WorkBuddy desktop would write ' + $targetPath + ' (no changes made).')
        }

        $backupName = $null
        try {
            if (-not (Test-Path -LiteralPath $workBuddyDir -PathType Container)) {
                New-Item -ItemType Directory -Path $workBuddyDir -Force -ErrorAction Stop | Out-Null
                Write-Host ('Created directory: ' + $workBuddyDir)
            }
            if ($fileExists) {
                $backupName = Copy-AiqsBackup -TargetPath $targetPath
                Write-Host ('Backup: ' + $backupName)
            }
            [System.IO.File]::WriteAllText($targetPath, $jsonText, $Utf8)
            Write-Host ('Wrote config: ' + $targetPath)
        } catch {
            $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
            Write-Host ('WorkBuddy desktop write failed: ' + $safeMessage) -ForegroundColor Red
            return ('Configuration failed: WorkBuddy desktop write failed: ' + $safeMessage)
        }

        Write-Host 'Reload: WorkBuddy desktop auto-reloads models.json (no restart needed).'
        $summaryParts = New-Object System.Collections.ArrayList
        [void]$summaryParts.Add('Configured WorkBuddy desktop: wrote ' + $targetPath + '.')
        if ($null -ne $backupName) {
            [void]$summaryParts.Add('Backup: ' + $backupName + '.')
        }
        [void]$summaryParts.Add('Reload: WorkBuddy desktop auto-reloads models.json (no restart needed).')
        return ($summaryParts.ToArray() -join ' ')
    }

    function Configure-CodeBuddyTool {
        param(
            [AllowNull()][hashtable]$Paths,
            [string]$KeyToStore,
            [bool]$DryRun,
            [bool]$SkipConfirmation,
            [System.Text.Encoding]$Utf8
        )

        if ($null -eq $Paths) {
            $message = 'Configuration failed: user profile path is not available.'
            Write-Host $message -ForegroundColor Red
            return $message
        }

        $codeBuddyDir = [string]$Paths['CodeBuddyDir']
        $modelsPath = [string]$Paths['CodeBuddyModels']
        $settingsPath = [string]$Paths['CodeBuddySettings']
        $summary = Get-AgentToolConfigureSummary -ToolId 'codebuddy' -Paths $Paths
        $modelsExists = Test-Path -LiteralPath $modelsPath -PathType Leaf
        $settingsExists = Test-Path -LiteralPath $settingsPath -PathType Leaf

        Write-Host ''
        Write-Host 'Configuring CodeBuddy CLI...' -ForegroundColor Cyan
        Write-Host ('Targets: ' + $modelsPath + ', ' + $settingsPath)
        Write-Host ('Changes: ' + $summary)

        $modelsObject = [pscustomobject][ordered]@{}
        $existingModels = New-Object System.Collections.ArrayList
        $availableModels = $null
        $availableModelsExist = $false

        if ($modelsExists) {
            $parsedModels = Read-JsonFileValue -Path $modelsPath -Utf8 $Utf8
            if (-not $parsedModels['Ok']) {
                $safeMessage = Scrub-Secret -Text ([string]$parsedModels['Error']) -Secret $KeyToStore
                Write-Host ('Invalid JSON in ' + $modelsPath + ': ' + $safeMessage) -ForegroundColor Red
                return ('CodeBuddy CLI was not configured: invalid JSON in ' + $modelsPath + ': ' + $safeMessage)
            }
            $modelsValue = $parsedModels['Value']
            if (-not (Test-JsonObjectValue -Value $modelsValue)) {
                $message = 'Expected a top-level JSON object in ' + $modelsPath + '.'
                Write-Host $message -ForegroundColor Red
                return ('CodeBuddy CLI was not configured: ' + $message)
            }
            $modelsObject = $modelsValue

            $modelsProperty = Get-JsonObjectProperty -Object $modelsObject -Name 'models'
            if ($modelsProperty['Exists']) {
                if (-not (Test-JsonArrayValue -Value $modelsProperty['Value'])) {
                    $message = 'Expected "models" to be a JSON array in ' + $modelsPath + '.'
                    Write-Host $message -ForegroundColor Red
                    return ('CodeBuddy CLI was not configured: ' + $message)
                }
                foreach ($item in @($modelsProperty['Value'])) {
                    [void]$existingModels.Add($item)
                }
            }

            $availableProperty = Get-JsonObjectProperty -Object $modelsObject -Name 'availableModels'
            if ($availableProperty['Exists'] -and $null -ne $availableProperty['Value']) {
                if (-not (Test-JsonArrayValue -Value $availableProperty['Value'])) {
                    $message = 'Expected "availableModels" to be a JSON array in ' + $modelsPath + '.'
                    Write-Host $message -ForegroundColor Red
                    return ('CodeBuddy CLI was not configured: ' + $message)
                }
                $availableModelsExist = $true
                $availableModels = New-Object System.Collections.ArrayList
                foreach ($availableId in @($availableProperty['Value'])) {
                    [void]$availableModels.Add($availableId)
                }
            }
        }

        $settingsObject = [pscustomobject][ordered]@{}
        if ($settingsExists) {
            $parsedSettings = Read-JsonFileValue -Path $settingsPath -Utf8 $Utf8
            if (-not $parsedSettings['Ok']) {
                $safeMessage = Scrub-Secret -Text ([string]$parsedSettings['Error']) -Secret $KeyToStore
                Write-Host ('Invalid JSON in ' + $settingsPath + ': ' + $safeMessage) -ForegroundColor Red
                return ('CodeBuddy CLI was not configured: invalid JSON in ' + $settingsPath + ': ' + $safeMessage)
            }
            $settingsValue = $parsedSettings['Value']
            if (-not (Test-JsonObjectValue -Value $settingsValue)) {
                $message = 'Expected a top-level JSON object in ' + $settingsPath + '.'
                Write-Host $message -ForegroundColor Red
                return ('CodeBuddy CLI was not configured: ' + $message)
            }
            $settingsObject = $settingsValue
        }

        $entryKey = $KeyToStore
        if ($DryRun) {
            $entryKey = '[redacted]'
        }
        $newEntry = New-CodeBuddyModelEntry -KeyValue $entryKey
        $mergedModels = New-Object System.Collections.ArrayList
        $replaced = $false
        foreach ($item in $existingModels) {
            $itemId = $null
            if (Test-JsonObjectValue -Value $item) {
                $idResult = Get-JsonObjectProperty -Object $item -Name 'id'
                if ($idResult['Exists'] -and $null -ne $idResult['Value']) {
                    $itemId = [string]$idResult['Value']
                }
            }
            if ($null -ne $itemId -and $itemId -ceq $defaultModelId) {
                if (-not $replaced) {
                    [void]$mergedModels.Add($newEntry)
                    $replaced = $true
                }
            } else {
                [void]$mergedModels.Add($item)
            }
        }
        if (-not $replaced) {
            [void]$mergedModels.Add($newEntry)
        }

        Set-JsonObjectProperty -Object $modelsObject -Name 'models' -Value ([object[]]$mergedModels.ToArray())

        if ($availableModelsExist -and $null -ne $availableModels -and $availableModels.Count -gt 0) {
            $hasAvailableId = $false
            foreach ($availableId in $availableModels) {
                if ($null -ne $availableId -and ([string]$availableId) -ceq $defaultModelId) {
                    $hasAvailableId = $true
                    break
                }
            }
            if (-not $hasAvailableId) {
                [void]$availableModels.Add($defaultModelId)
                Set-JsonObjectProperty -Object $modelsObject -Name 'availableModels' -Value ([object[]]$availableModels.ToArray())
            }
        }

        Set-JsonObjectProperty -Object $settingsObject -Name 'model' -Value $defaultModelId

        $modelsJsonText = (ConvertTo-PrettyJson -Value $modelsObject -Depth 20) + [Environment]::NewLine
        $settingsJsonText = (ConvertTo-PrettyJson -Value $settingsObject -Depth 20) + [Environment]::NewLine

        if (-not $SkipConfirmation) {
            if (-not (Read-YesNo -Prompt 'Write these changes?')) {
                Write-Host 'Configuration cancelled. No changes were made.'
                return $null
            }
        }

        if ($DryRun) {
            Write-Host '[dry-run] No files or backups will be made.'
            if (-not (Test-Path -LiteralPath $codeBuddyDir -PathType Container)) {
                Write-Host ('[dry-run] Would create directory: ' + $codeBuddyDir)
            }
            if ($modelsExists) {
                $modelsBackupName = [System.IO.Path]::GetFileName((Get-AiqsBackupPath -TargetPath $modelsPath))
                Write-Host ('[dry-run] Would back up existing models file to: ' + $modelsBackupName)
            }
            if ($settingsExists) {
                $settingsBackupName = [System.IO.Path]::GetFileName((Get-AiqsBackupPath -TargetPath $settingsPath))
                Write-Host ('[dry-run] Would back up existing settings file to: ' + $settingsBackupName)
            }
            $displayModelsJsonText = Scrub-Secret -Text $modelsJsonText -Secret $KeyToStore
            $displaySettingsJsonText = Scrub-Secret -Text $settingsJsonText -Secret $KeyToStore
            Write-Host ('[dry-run] Would write ' + $modelsPath + ' (UTF-8 without BOM):')
            Write-Host $displayModelsJsonText
            Write-Host ('[dry-run] Would write ' + $settingsPath + ' (UTF-8 without BOM):')
            Write-Host $displaySettingsJsonText
            Write-Host '[dry-run] Reload: restart CodeBuddy CLI or start a new session.'
            return ('Dry run: CodeBuddy CLI would write ' + $modelsPath + ' and ' + $settingsPath + ' (no changes made).')
        }

        $modelsBackupName = $null
        $settingsBackupName = $null
        try {
            if (-not (Test-Path -LiteralPath $codeBuddyDir -PathType Container)) {
                New-Item -ItemType Directory -Path $codeBuddyDir -Force -ErrorAction Stop | Out-Null
                Write-Host ('Created directory: ' + $codeBuddyDir)
            }
            if ($modelsExists) {
                $modelsBackupName = Copy-AiqsBackup -TargetPath $modelsPath
                Write-Host ('Backup: ' + $modelsBackupName)
            }
            if ($settingsExists) {
                $settingsBackupName = Copy-AiqsBackup -TargetPath $settingsPath
                Write-Host ('Backup: ' + $settingsBackupName)
            }
            [System.IO.File]::WriteAllText($modelsPath, $modelsJsonText, $Utf8)
            Write-Host ('Wrote config: ' + $modelsPath)
            [System.IO.File]::WriteAllText($settingsPath, $settingsJsonText, $Utf8)
            Write-Host ('Wrote config: ' + $settingsPath)
        } catch {
            $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
            Write-Host ('CodeBuddy CLI write failed: ' + $safeMessage) -ForegroundColor Red
            return ('Configuration failed: CodeBuddy CLI write failed: ' + $safeMessage)
        }

        Write-Host 'Reload: restart CodeBuddy CLI or start a new session.'
        $summaryParts = New-Object System.Collections.ArrayList
        [void]$summaryParts.Add('Configured CodeBuddy CLI: wrote ' + $modelsPath + ' and ' + $settingsPath + '.')
        if ($null -ne $modelsBackupName) {
            [void]$summaryParts.Add('Backup: ' + $modelsBackupName + '.')
        }
        if ($null -ne $settingsBackupName) {
            [void]$summaryParts.Add('Backup: ' + $settingsBackupName + '.')
        }
        [void]$summaryParts.Add('Reload: restart CodeBuddy CLI or start a new session.')
        return ($summaryParts.ToArray() -join ' ')
    }

    function Configure-ClaudeTool {
        param(
            [AllowNull()][hashtable]$Paths,
            [string]$KeyToStore,
            [bool]$DryRun,
            [bool]$SkipConfirmation,
            [System.Text.Encoding]$Utf8
        )

        if ($null -eq $Paths) {
            $message = 'Configuration failed: user profile path is not available.'
            Write-Host $message -ForegroundColor Red
            return $message
        }

        $claudeDir = [string]$Paths['ClaudeDir']
        $targetPath = [string]$Paths['ClaudeSettings']
        $summary = Get-AgentToolConfigureSummary -ToolId 'claude' -Paths $Paths
        $fileExists = Test-Path -LiteralPath $targetPath -PathType Leaf

        Write-Host ''
        Write-Host 'Configuring Claude Code...' -ForegroundColor Cyan
        Write-Host ('Target: ' + $targetPath)
        Write-Host ('Changes: ' + $summary)

        $settingsObject = [pscustomobject][ordered]@{}
        if ($fileExists) {
            $parsed = Read-JsonFileValue -Path $targetPath -Utf8 $Utf8
            if (-not $parsed['Ok']) {
                $safeMessage = Scrub-Secret -Text ([string]$parsed['Error']) -Secret $KeyToStore
                Write-Host ('Invalid JSON in ' + $targetPath + ': ' + $safeMessage) -ForegroundColor Red
                return ('Claude Code was not configured: invalid JSON in ' + $targetPath + ': ' + $safeMessage)
            }
            $parsedValue = $parsed['Value']
            if (-not (Test-JsonObjectValue -Value $parsedValue)) {
                $message = 'Expected a top-level JSON object in ' + $targetPath + '.'
                Write-Host $message -ForegroundColor Red
                return ('Claude Code was not configured: ' + $message)
            }
            $settingsObject = $parsedValue
        }

        $envProperty = Get-JsonObjectProperty -Object $settingsObject -Name 'env'
        if ($envProperty['Exists']) {
            if (-not (Test-JsonObjectValue -Value $envProperty['Value'])) {
                $message = 'Expected "env" to be a JSON object in ' + $targetPath + '.'
                Write-Host $message -ForegroundColor Red
                return ('Claude Code was not configured: ' + $message)
            }
            $envObject = $envProperty['Value']
        } else {
            $envObject = [pscustomobject][ordered]@{}
            Set-JsonObjectProperty -Object $settingsObject -Name 'env' -Value $envObject
        }

        $entryKey = $KeyToStore
        if ($DryRun) {
            $entryKey = '[redacted]'
        }
        Set-JsonObjectProperty -Object $envObject -Name 'ANTHROPIC_BASE_URL' -Value $claudeBaseUrl
        Set-JsonObjectProperty -Object $envObject -Name 'ANTHROPIC_AUTH_TOKEN' -Value $entryKey
        Set-JsonObjectProperty -Object $envObject -Name 'ANTHROPIC_MODEL' -Value $defaultModelId
        Set-JsonObjectProperty -Object $envObject -Name 'ANTHROPIC_SMALL_FAST_MODEL' -Value $defaultModelId

        $jsonText = (ConvertTo-PrettyJson -Value $settingsObject -Depth 20) + [Environment]::NewLine

        if (-not $SkipConfirmation) {
            if (-not (Read-YesNo -Prompt 'Write these changes?')) {
                Write-Host 'Configuration cancelled. No changes were made.'
                return $null
            }
        }

        if ($DryRun) {
            Write-Host '[dry-run] No files or backups will be made.'
            if (-not (Test-Path -LiteralPath $claudeDir -PathType Container)) {
                Write-Host ('[dry-run] Would create directory: ' + $claudeDir)
            }
            if ($fileExists) {
                $backupName = [System.IO.Path]::GetFileName((Get-AiqsBackupPath -TargetPath $targetPath))
                Write-Host ('[dry-run] Would back up existing file to: ' + $backupName)
            }
            $displayJsonText = Scrub-Secret -Text $jsonText -Secret $KeyToStore
            Write-Host ('[dry-run] Would write ' + $targetPath + ' (UTF-8 without BOM):')
            Write-Host $displayJsonText
            Write-Host '[dry-run] Reload: restart Claude Code or start a new session.'
            return ('Dry run: Claude Code would write ' + $targetPath + ' (no changes made).')
        }

        $backupName = $null
        try {
            if (-not (Test-Path -LiteralPath $claudeDir -PathType Container)) {
                New-Item -ItemType Directory -Path $claudeDir -Force -ErrorAction Stop | Out-Null
                Write-Host ('Created directory: ' + $claudeDir)
            }
            if ($fileExists) {
                $backupName = Copy-AiqsBackup -TargetPath $targetPath
                Write-Host ('Backup: ' + $backupName)
            }
            [System.IO.File]::WriteAllText($targetPath, $jsonText, $Utf8)
            Write-Host ('Wrote config: ' + $targetPath)
        } catch {
            $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
            Write-Host ('Claude Code write failed: ' + $safeMessage) -ForegroundColor Red
            return ('Configuration failed: Claude Code write failed: ' + $safeMessage)
        }

        Write-Host 'Reload: restart Claude Code or start a new session.'
        $summaryParts = New-Object System.Collections.ArrayList
        [void]$summaryParts.Add('Configured Claude Code: wrote ' + $targetPath + '.')
        if ($null -ne $backupName) {
            [void]$summaryParts.Add('Backup: ' + $backupName + '.')
        }
        [void]$summaryParts.Add('Reload: restart Claude Code or start a new session.')
        return ($summaryParts.ToArray() -join ' ')
    }

    function Configure-OpenCodeTool {
        param(
            [AllowNull()][hashtable]$Paths,
            [string]$KeyToStore,
            [bool]$DryRun,
            [bool]$SkipConfirmation,
            [System.Text.Encoding]$Utf8
        )

        if ($null -eq $Paths) {
            $message = 'Configuration failed: user profile path is not available.'
            Write-Host $message -ForegroundColor Red
            return $message
        }

        $openCodeDir = [string]$Paths['OpenCodeDir']
        $targetPath = [string]$Paths['OpenCodeConfig']
        $summary = Get-AgentToolConfigureSummary -ToolId 'opencode' -Paths $Paths
        $fileExists = Test-Path -LiteralPath $targetPath -PathType Leaf

        Write-Host ''
        Write-Host 'Configuring OpenCode...' -ForegroundColor Cyan
        Write-Host ('Target: ' + $targetPath)
        Write-Host ('Changes: ' + $summary)

        $configObject = [pscustomobject][ordered]@{}
        if ($fileExists) {
            $parsed = Read-JsonFileValue -Path $targetPath -Utf8 $Utf8
            if (-not $parsed['Ok']) {
                $safeMessage = Scrub-Secret -Text ([string]$parsed['Error']) -Secret $KeyToStore
                Write-Host ('Invalid JSON in ' + $targetPath + ': ' + $safeMessage) -ForegroundColor Red
                return ('OpenCode was not configured: invalid JSON in ' + $targetPath + ': ' + $safeMessage)
            }
            $parsedValue = $parsed['Value']
            if (-not (Test-JsonObjectValue -Value $parsedValue)) {
                $message = 'Expected a top-level JSON object in ' + $targetPath + '.'
                Write-Host $message -ForegroundColor Red
                return ('OpenCode was not configured: ' + $message)
            }
            $configObject = $parsedValue
        } else {
            Set-JsonObjectProperty -Object $configObject -Name '$schema' -Value 'https://opencode.ai/config.json'
        }

        $providerProperty = Get-JsonObjectProperty -Object $configObject -Name 'provider'
        if ($providerProperty['Exists']) {
            if (-not (Test-JsonObjectValue -Value $providerProperty['Value'])) {
                $message = 'Expected "provider" to be a JSON object in ' + $targetPath + '.'
                Write-Host $message -ForegroundColor Red
                return ('OpenCode was not configured: ' + $message)
            }
            $providerObject = $providerProperty['Value']
        } else {
            $providerObject = [pscustomobject][ordered]@{}
            Set-JsonObjectProperty -Object $configObject -Name 'provider' -Value $providerObject
        }

        $newApiProperty = Get-JsonObjectProperty -Object $providerObject -Name 'newapi'
        if ($newApiProperty['Exists']) {
            if (-not (Test-JsonObjectValue -Value $newApiProperty['Value'])) {
                $message = 'Expected "provider.newapi" to be a JSON object in ' + $targetPath + '.'
                Write-Host $message -ForegroundColor Red
                return ('OpenCode was not configured: ' + $message)
            }
            $newApiObject = $newApiProperty['Value']
        } else {
            $newApiObject = [pscustomobject][ordered]@{}
            Set-JsonObjectProperty -Object $providerObject -Name 'newapi' -Value $newApiObject
        }

        $optionsProperty = Get-JsonObjectProperty -Object $newApiObject -Name 'options'
        if ($optionsProperty['Exists']) {
            if (-not (Test-JsonObjectValue -Value $optionsProperty['Value'])) {
                $message = 'Expected "provider.newapi.options" to be a JSON object in ' + $targetPath + '.'
                Write-Host $message -ForegroundColor Red
                return ('OpenCode was not configured: ' + $message)
            }
            $optionsObject = $optionsProperty['Value']
        } else {
            $optionsObject = [pscustomobject][ordered]@{}
            Set-JsonObjectProperty -Object $newApiObject -Name 'options' -Value $optionsObject
        }

        $modelsProperty = Get-JsonObjectProperty -Object $newApiObject -Name 'models'
        if ($modelsProperty['Exists']) {
            if (-not (Test-JsonObjectValue -Value $modelsProperty['Value'])) {
                $message = 'Expected "provider.newapi.models" to be a JSON object in ' + $targetPath + '.'
                Write-Host $message -ForegroundColor Red
                return ('OpenCode was not configured: ' + $message)
            }
            $modelsObject = $modelsProperty['Value']
        } else {
            $modelsObject = [pscustomobject][ordered]@{}
            Set-JsonObjectProperty -Object $newApiObject -Name 'models' -Value $modelsObject
        }

        $modelProperty = Get-JsonObjectProperty -Object $modelsObject -Name $defaultModelId
        if ($modelProperty['Exists'] -and $null -ne $modelProperty['Value']) {
            if (-not (Test-JsonObjectValue -Value $modelProperty['Value'])) {
                $message = 'Expected provider.newapi.models["' + $defaultModelId + '"] to be a JSON object in ' + $targetPath + '.'
                Write-Host $message -ForegroundColor Red
                return ('OpenCode was not configured: ' + $message)
            }
            $modelObject = $modelProperty['Value']
        } else {
            $modelObject = [pscustomobject][ordered]@{}
            Set-JsonObjectProperty -Object $modelsObject -Name $defaultModelId -Value $modelObject
        }

        $entryKey = $KeyToStore
        if ($DryRun) {
            $entryKey = '[redacted]'
        }
        Set-JsonObjectProperty -Object $newApiObject -Name 'npm' -Value '@ai-sdk/openai-compatible'
        Set-JsonObjectProperty -Object $newApiObject -Name 'name' -Value 'NewAPI'
        Set-JsonObjectProperty -Object $optionsObject -Name 'baseURL' -Value $defaultBaseUrl
        Set-JsonObjectProperty -Object $optionsObject -Name 'apiKey' -Value $entryKey
        Set-JsonObjectProperty -Object $modelObject -Name 'name' -Value $defaultDisplayName
        Set-JsonObjectProperty -Object $configObject -Name 'model' -Value ('newapi/' + $defaultModelId)

        $jsonText = (ConvertTo-PrettyJson -Value $configObject -Depth 20) + [Environment]::NewLine

        if (-not $SkipConfirmation) {
            if (-not (Read-YesNo -Prompt 'Write these changes?')) {
                Write-Host 'Configuration cancelled. No changes were made.'
                return $null
            }
        }

        if ($DryRun) {
            Write-Host '[dry-run] No files or backups will be made.'
            if (-not (Test-Path -LiteralPath $openCodeDir -PathType Container)) {
                Write-Host ('[dry-run] Would create directory: ' + $openCodeDir)
            }
            if ($fileExists) {
                $backupName = [System.IO.Path]::GetFileName((Get-AiqsBackupPath -TargetPath $targetPath))
                Write-Host ('[dry-run] Would back up existing file to: ' + $backupName)
            }
            $displayJsonText = Scrub-Secret -Text $jsonText -Secret $KeyToStore
            Write-Host ('[dry-run] Would write ' + $targetPath + ' (UTF-8 without BOM):')
            Write-Host $displayJsonText
            Write-Host '[dry-run] Reload: restart OpenCode or start a new session.'
            return ('Dry run: OpenCode would write ' + $targetPath + ' (no changes made).')
        }

        $backupName = $null
        try {
            if (-not (Test-Path -LiteralPath $openCodeDir -PathType Container)) {
                New-Item -ItemType Directory -Path $openCodeDir -Force -ErrorAction Stop | Out-Null
                Write-Host ('Created directory: ' + $openCodeDir)
            }
            if ($fileExists) {
                $backupName = Copy-AiqsBackup -TargetPath $targetPath
                Write-Host ('Backup: ' + $backupName)
            }
            [System.IO.File]::WriteAllText($targetPath, $jsonText, $Utf8)
            Write-Host ('Wrote config: ' + $targetPath)
        } catch {
            $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
            Write-Host ('OpenCode write failed: ' + $safeMessage) -ForegroundColor Red
            return ('Configuration failed: OpenCode write failed: ' + $safeMessage)
        }

        Write-Host 'Reload: restart OpenCode or start a new session.'
        $summaryParts = New-Object System.Collections.ArrayList
        [void]$summaryParts.Add('Configured OpenCode: wrote ' + $targetPath + '.')
        if ($null -ne $backupName) {
            [void]$summaryParts.Add('Backup: ' + $backupName + '.')
        }
        [void]$summaryParts.Add('Reload: restart OpenCode or start a new session.')
        return ($summaryParts.ToArray() -join ' ')
    }

    function Invoke-ToolConfigure {
        param(
            [string]$ToolId,
            [AllowNull()][hashtable]$Paths,
            [string]$KeyToStore,
            [bool]$DryRun,
            [bool]$SkipConfirmation,
            [System.Text.Encoding]$Utf8
        )

        switch ($ToolId) {
            'codex' {
                return Configure-CodexTool -Paths $Paths -KeyToStore $KeyToStore -DryRun $DryRun -SkipConfirmation $SkipConfirmation -Utf8 $Utf8
            }
            'workbuddy' {
                return Configure-WorkBuddyTool -Paths $Paths -KeyToStore $KeyToStore -DryRun $DryRun -SkipConfirmation $SkipConfirmation -Utf8 $Utf8
            }
            'codebuddy' {
                return Configure-CodeBuddyTool -Paths $Paths -KeyToStore $KeyToStore -DryRun $DryRun -SkipConfirmation $SkipConfirmation -Utf8 $Utf8
            }
            'claude' {
                return Configure-ClaudeTool -Paths $Paths -KeyToStore $KeyToStore -DryRun $DryRun -SkipConfirmation $SkipConfirmation -Utf8 $Utf8
            }
            'opencode' {
                return Configure-OpenCodeTool -Paths $Paths -KeyToStore $KeyToStore -DryRun $DryRun -SkipConfirmation $SkipConfirmation -Utf8 $Utf8
            }
            default {
                $message = 'Configuration failed: unknown agent tool "' + $ToolId + '".'
                Write-Host $message -ForegroundColor Red
                return $message
            }
        }
    }

    function Invoke-SetupMenu {
        param(
            [string]$KeyToStore,
            [bool]$DryRun,
            [bool]$AllowQuit,
            [System.Text.Encoding]$Utf8,
            [ref]$QuitRequested
        )

        $paths = Get-AiqsPaths
        Write-Host 'Checking for installed agent tools...'
        $tools = @(Get-DetectedAgentTools -Paths $paths)
        $summaryParts = New-Object System.Collections.ArrayList

        if ($tools.Count -eq 0) {
            Write-Host 'No agent tools were detected.'
            Write-Host 'Config writing needs an installed tool; /setup can be run later.'
            return 'No agent tools were detected; no configuration was written.'
        }

        $configuredIds = @{}

        while ($true) {
            Write-Host ''
            Write-Host 'Detected agent tools:' -ForegroundColor Cyan
            for ($toolIndex = 0; $toolIndex -lt $tools.Count; $toolIndex++) {
                $tool = $tools[$toolIndex]
                $line = '  ' + ($toolIndex + 1) + '. ' + ([string]$tool['Name']).PadRight(25) +
                    ' (' + (@($tool['Evidence']) -join '; ') + ')'
                if ($configuredIds.ContainsKey([string]$tool['Id'])) {
                    $line += ' [configured]'
                }
                Write-Host $line
            }
            Write-Host '  a. Configure ALL detected tools'
            Write-Host '  Enter / 0. Skip, go to chat'
            if ($AllowQuit) {
                Write-Host '  q. Quit'
            } else {
                Write-Host '  q. Return to chat'
            }
            Write-Host ''

            if ([Console]::IsInputRedirected) {
                Write-Host 'Choose:'
            }
            $choice = Read-InputLine -Prompt 'Choose'
            if ($null -eq $choice) {
                break
            }
            $trimmedChoice = $choice.Trim()
            if ($trimmedChoice.Length -eq 0 -or $trimmedChoice -eq '0') {
                break
            }
            if ($trimmedChoice -ieq 'q') {
                if ($AllowQuit) {
                    $QuitRequested.Value = $true
                }
                break
            }

            if ($trimmedChoice -ieq 'a') {
                Write-Host ''
                Write-Host 'Configure ALL detected tools:' -ForegroundColor Cyan
                foreach ($tool in $tools) {
                    $toolSummary = Get-AgentToolConfigureSummary -ToolId ([string]$tool['Id']) -Paths $paths
                    Write-Host ('  - ' + [string]$tool['Name'] + ': ' + $toolSummary)
                }
                if ($DryRun) {
                    Write-Host 'Dry-run mode: no files, backups, or downloads will be changed.' -ForegroundColor Yellow
                }
                if (-not (Read-YesNo -Prompt 'Apply these changes to all detected tools?')) {
                    Write-Host 'Configuration cancelled. No changes were made.'
                    continue
                }

                foreach ($tool in $tools) {
                    $toolId = [string]$tool['Id']
                    $result = $null
                    try {
                        $result = Invoke-ToolConfigure -ToolId $toolId -Paths $paths -KeyToStore $KeyToStore -DryRun $DryRun -SkipConfirmation $true -Utf8 $Utf8
                    } catch {
                        $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
                        $result = 'Configuration failed: ' + [string]$tool['Name'] + ': ' + $safeMessage
                        Write-Host $result -ForegroundColor Red
                    }
                    if (-not [string]::IsNullOrWhiteSpace($result)) {
                        [void]$summaryParts.Add($result)
                    }
                    if ($null -ne $result -and $result.StartsWith('Configured ', [System.StringComparison]::Ordinal)) {
                        $configuredIds[$toolId] = $true
                    }
                }
                continue
            }

            $selectedIndex = 0
            if (-not [int]::TryParse($trimmedChoice, [ref]$selectedIndex) -or $selectedIndex -lt 1 -or $selectedIndex -gt $tools.Count) {
                Write-Host 'Invalid choice. Enter a tool number, a, 0, or q.'
                continue
            }

            $tool = $tools[$selectedIndex - 1]
            $toolId = [string]$tool['Id']
            $result = $null
            try {
                $result = Invoke-ToolConfigure -ToolId $toolId -Paths $paths -KeyToStore $KeyToStore -DryRun $DryRun -SkipConfirmation $false -Utf8 $Utf8
            } catch {
                $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
                $result = 'Configuration failed: ' + [string]$tool['Name'] + ': ' + $safeMessage
                Write-Host $result -ForegroundColor Red
            }
            if (-not [string]::IsNullOrWhiteSpace($result)) {
                [void]$summaryParts.Add($result)
            }
            if ($null -ne $result -and $result.StartsWith('Configured ', [System.StringComparison]::Ordinal)) {
                $configuredIds[$toolId] = $true
            }
        }

        return ($summaryParts.ToArray() -join ' ')
    }

    try {
        $apiKey = $env:AIQS_API_KEY
        Remove-Item Env:AIQS_API_KEY -ErrorAction SilentlyContinue

        Scrub-HistoryFile -KeyToScrub $apiKey

        $model = 'workbuddy/deepseek-v4.1-flash'
        if (-not [string]::IsNullOrWhiteSpace($env:AIQS_MODEL)) {
            $model = $env:AIQS_MODEL.Trim()
        }

        $baseUrl = 'https://newapi.dapeng.uno/v1'
        if (-not [string]::IsNullOrWhiteSpace($env:AIQS_BASE_URL)) {
            $baseUrl = $env:AIQS_BASE_URL.Trim().TrimEnd('/')
        }

        if ([string]::IsNullOrWhiteSpace($apiKey)) {
            Write-Host 'Error: AIQS_API_KEY is not set. Set it first: $env:AIQS_API_KEY=''sk-...''' -ForegroundColor Red
            return
        }

        $systemPrompt = 'You are a Windows AI-environment setup assistant running in a terminal on the user''s PC. ' +
            'Reply in the user''s language. ' +
            'Use run_powershell to inspect before changing anything. ' +
            'Explain briefly before destructive actions. ' +
            'Write PowerShell 5.1 syntax (no &&, chain with ;). ' +
            '/setup detects installed agent tools and writes their API configuration only after confirmation. ' +
            'Never print, echo, or reveal API keys, tokens, or environment variable values that may contain them. ' +
            'If a command is declined, continue gracefully without retrying it.'

        $toolDefinitions = [object[]]@(
            @{
                type = 'function'
                function = @{
                    name = 'run_powershell'
                    description = 'Runs a PowerShell 5.1 command on the user''s Windows machine. The user confirms each command before execution. Returns the exit code and combined stdout/stderr output.'
                    parameters = @{
                        type = 'object'
                        properties = @{
                            command = @{
                                type = 'string'
                                description = 'The PowerShell 5.1 command to run. Do not use &&; chain commands with ;.'
                            }
                            timeout_seconds = @{
                                type = 'integer'
                                description = 'Optional timeout in seconds. Default 120; clamped to 5-600.'
                            }
                        }
                        required = [object[]]@('command')
                    }
                }
            }
        )

        $history = New-Object System.Collections.ArrayList
        [void]$history.Add(@{ role = 'system'; content = $systemPrompt })

        $toolsEnabled = $true
        $allowAllCommands = $false

        Write-Host ''
        Write-Host 'AI Quick Start - Agent Chat' -ForegroundColor Cyan
        Write-Host ('Model:    ' + (Scrub-Secret -Text $model -Secret $apiKey))
        Write-Host ('Base URL: ' + (Scrub-Secret -Text $baseUrl -Secret $apiKey))
        Write-Host 'Tools:    run_powershell (enabled; every command is confirmed)'
        Write-Host 'Commands: /exit, /quit, /clear, /model [name], /tools [on|off], /setup, /help'
        Write-Host ''

        $setupDryRun = ($env:AIQS_SETUP_DRYRUN -eq '1')
        $forceSetup = ($env:AIQS_SETUP -eq '1')
        $skipSetupPrompt = ($env:AIQS_SKIP_SETUP_PROMPT -eq '1')
        $runSetupMenu = $false
        if ($forceSetup) {
            $runSetupMenu = $true
        } elseif (-not $skipSetupPrompt -and -not [Console]::IsInputRedirected) {
            $runSetupMenu = $true
        }

        if ($runSetupMenu) {
            $menuQuitRequested = $false
            $setupSummary = Invoke-SetupMenu -KeyToStore $apiKey -DryRun $setupDryRun -AllowQuit $true -Utf8 $utf8NoBom -QuitRequested ([ref]$menuQuitRequested)
            if (-not [string]::IsNullOrWhiteSpace($setupSummary)) {
                $safeSummary = Scrub-Secret -Text $setupSummary -Secret $apiKey
                [void]$history.Add(@{ role = 'system'; content = ('Setup result: ' + $safeSummary) })
            }
            if ($menuQuitRequested) {
                return
            }
        }

        while ($true) {
            $line = Read-InputLine -Prompt 'You'
            if ($null -eq $line) {
                break
            }

            $inputText = $line.Trim()
            if ($inputText.Length -eq 0) {
                continue
            }

            if ($inputText -ieq '/exit' -or $inputText -ieq '/quit') {
                break
            }

            if ($inputText -ieq '/clear') {
                $history.Clear()
                [void]$history.Add(@{ role = 'system'; content = $systemPrompt })
                Write-Host 'Conversation history cleared.'
                continue
            }

            if ($inputText -ieq '/help') {
                Show-CommandList
                continue
            }

            if ($inputText -match '^/model(?:\s+(.*))?$') {
                $requestedModel = $Matches[1]
                if ([string]::IsNullOrWhiteSpace($requestedModel)) {
                    Write-Host ('Current model: ' + (Scrub-Secret -Text $model -Secret $apiKey))
                } else {
                    $model = $requestedModel.Trim()
                    Write-Host ('Model switched to: ' + (Scrub-Secret -Text $model -Secret $apiKey))
                }
                continue
            }

            if ($inputText -match '^/tools(?:\s+(.*))?$') {
                $toolsArgument = $Matches[1]
                if ([string]::IsNullOrWhiteSpace($toolsArgument)) {
                    if ($toolsEnabled) {
                        Write-Host 'Tools are on.'
                    } else {
                        Write-Host 'Tools are off.'
                    }
                } elseif ($toolsArgument.Trim() -ieq 'on') {
                    $toolsEnabled = $true
                    Write-Host 'Tools enabled.'
                } elseif ($toolsArgument.Trim() -ieq 'off') {
                    $toolsEnabled = $false
                    Write-Host 'Tools disabled.'
                } else {
                    Write-Host 'Usage: /tools [on|off]'
                }
                continue
            }

            if ($inputText -ieq '/setup') {
                $menuQuitRequested = $false
                $setupSummary = Invoke-SetupMenu -KeyToStore $apiKey -DryRun $setupDryRun -AllowQuit $false -Utf8 $utf8NoBom -QuitRequested ([ref]$menuQuitRequested)
                if (-not [string]::IsNullOrWhiteSpace($setupSummary)) {
                    $safeSummary = Scrub-Secret -Text $setupSummary -Secret $apiKey
                    [void]$history.Add(@{ role = 'system'; content = ('Setup result: ' + $safeSummary) })
                }
                continue
            }

            $safeInputText = Scrub-Secret -Text $inputText -Secret $apiKey
            $userMessageIndex = $history.Count
            [void]$history.Add(@{ role = 'user'; content = $safeInputText })

            $toolRoundCount = 0

            while ($true) {
                $roundResult = Invoke-ChatCompletionRound -BaseUrl $baseUrl -ModelName $model -KeyToScrub $apiKey -Conversation $history -ToolsEnabled $toolsEnabled -ToolDefinitions $toolDefinitions -Utf8 $utf8NoBom

                if (-not $roundResult.Success) {
                    if ($toolRoundCount -eq 0 -and $history.Count -eq ($userMessageIndex + 1)) {
                        $lastEntry = $history[$history.Count - 1]
                        if ($null -ne $lastEntry -and $lastEntry['role'] -eq 'user') {
                            $history.RemoveAt($history.Count - 1)
                        }
                    }
                    break
                }

                $assistantText = [string]$roundResult.AssistantText
                $roundToolCalls = @($roundResult.ToolCalls)

                if ($roundToolCalls.Count -eq 0) {
                    if ($assistantText.Length -gt 0) {
                        [void]$history.Add(@{ role = 'assistant'; content = $assistantText })
                    }
                    break
                }

                if (-not $toolsEnabled) {
                    if ($assistantText.Length -gt 0) {
                        [void]$history.Add(@{ role = 'assistant'; content = $assistantText })
                    }
                    Write-Host 'Tools are disabled; the requested command was not run.' -ForegroundColor Yellow
                    break
                }

                if ($toolRoundCount -ge 15) {
                    if ($assistantText.Length -gt 0) {
                        [void]$history.Add(@{ role = 'assistant'; content = $assistantText })
                    }
                    Write-Host 'Stopped: reached the maximum of 15 tool rounds for this message.' -ForegroundColor Yellow
                    break
                }

                $toolRoundCount++

                $assistantToolCalls = New-Object System.Collections.ArrayList
                $preparedCalls = New-Object System.Collections.ArrayList

                foreach ($toolCall in $roundToolCalls) {
                    $callId = Scrub-Secret -Text ([string]$toolCall['Id']) -Secret $apiKey
                    if ([string]::IsNullOrWhiteSpace($callId)) {
                        $callId = 'call_aiqs_' + [Guid]::NewGuid().ToString('N')
                    }
                    $callName = Scrub-Secret -Text ([string]$toolCall['Name']) -Secret $apiKey
                    $callArguments = Scrub-Secret -Text ([string]$toolCall['Arguments']) -Secret $apiKey

                    [void]$preparedCalls.Add(@{
                        Id = $callId
                        Name = $callName
                        Arguments = $callArguments
                    })
                    [void]$assistantToolCalls.Add(@{
                        id = $callId
                        type = 'function'
                        function = @{
                            name = $callName
                            arguments = $callArguments
                        }
                    })
                }

                $assistantToolCallArray = [object[]]$assistantToolCalls.ToArray()
                $assistantEntry = @{
                    role = 'assistant'
                    content = $assistantText
                    tool_calls = $assistantToolCallArray
                }
                if ([string]::IsNullOrEmpty($assistantText)) {
                    $assistantEntry['content'] = $null
                }
                [void]$history.Add($assistantEntry)

                for ($callPosition = 0; $callPosition -lt $preparedCalls.Count; $callPosition++) {
                    $preparedCall = $preparedCalls[$callPosition]
                    $toolResultText = $null

                    try {
                        if ($preparedCall['Name'] -ne 'run_powershell') {
                            $toolResultText = 'Error: unknown tool "' + $preparedCall['Name'] + '". Only run_powershell is available. The command was not run.'
                        } elseif ([string]::IsNullOrWhiteSpace([string]$preparedCall['Arguments'])) {
                            $toolResultText = 'Error: tool call arguments are empty. The command was not run.'
                        } else {
                            $argumentsObject = $null
                            try {
                                $argumentsObject = ConvertFrom-Json -InputObject $preparedCall['Arguments'] -ErrorAction Stop
                            } catch {
                                $safeParseError = Scrub-Secret -Text $_.Exception.Message -Secret $apiKey
                                $toolResultText = 'Error: tool arguments were not valid JSON: ' + $safeParseError + ' The command was not run.'
                            }

                            if ($null -eq $toolResultText) {
                                $commandProperty = $null
                                if ($null -ne $argumentsObject) {
                                    $commandProperty = $argumentsObject.PSObject.Properties['command']
                                }
                                if ($null -eq $commandProperty -or $null -eq $commandProperty.Value -or -not ($commandProperty.Value -is [string]) -or [string]::IsNullOrWhiteSpace([string]$commandProperty.Value)) {
                                    $toolResultText = 'Error: required string argument "command" is missing or empty. The command was not run.'
                                } else {
                                    $commandText = [string]$commandProperty.Value
                                    $timeoutSeconds = 120
                                    $timeoutProperty = $argumentsObject.PSObject.Properties['timeout_seconds']
                                    if ($null -ne $timeoutProperty -and $null -ne $timeoutProperty.Value -and -not [string]::IsNullOrWhiteSpace([string]$timeoutProperty.Value)) {
                                        $parsedTimeout = 0
                                        if ([int]::TryParse([string]$timeoutProperty.Value, [ref]$parsedTimeout)) {
                                            $timeoutSeconds = $parsedTimeout
                                        } else {
                                            $toolResultText = 'Error: timeout_seconds must be an integer. The command was not run.'
                                        }
                                    }

                                    if ($null -eq $toolResultText) {
                                        if ($timeoutSeconds -lt 5) {
                                            $timeoutSeconds = 5
                                        }
                                        if ($timeoutSeconds -gt 600) {
                                            $timeoutSeconds = 600
                                        }

                                        $safeCommand = Scrub-Secret -Text $commandText -Secret $apiKey
                                        Write-Host ''
                                        Write-Host 'Command:' -ForegroundColor Cyan
                                        Write-Host $safeCommand

                                        $runCommand = $false
                                        if ($allowAllCommands) {
                                            Write-Host 'Running command (session allow-all).'
                                            $runCommand = $true
                                        } else {
                                            $confirmation = Read-ToolConfirmation
                                            if ($confirmation -eq 'y') {
                                                $runCommand = $true
                                            } elseif ($confirmation -eq 'a') {
                                                $allowAllCommands = $true
                                                $runCommand = $true
                                            }
                                        }

                                        if (-not $runCommand) {
                                            Write-Host 'Command declined.' -ForegroundColor Yellow
                                            $toolResultText = 'The user declined to run this command. The command was not run. Continue gracefully without retrying it.'
                                        } else {
                                            Write-Host 'Running...'
                                            $executionResult = Invoke-PowerShellToolCommand -CommandText $commandText -TimeoutSeconds $timeoutSeconds -KeyToScrub $apiKey -Utf8 $utf8NoBom

                                            if ($executionResult.TimedOut) {
                                                Write-Host ('Command timed out after ' + $executionResult.TimeoutSeconds + ' seconds and was killed.') -ForegroundColor Yellow
                                            } else {
                                                Write-Host ('Exit code: ' + $executionResult.ExitCode)
                                            }
                                            Write-Host 'Output preview:'
                                            Write-Host (Get-OutputPreview -Text $executionResult.Output -MaxLines 20)

                                            $statusLine = ''
                                            if ($executionResult.TimedOut) {
                                                $statusLine = 'Command timed out after ' + $executionResult.TimeoutSeconds + ' seconds and was killed.'
                                            }
                                            $toolResultText = Format-ToolResult -StatusLine $statusLine -ExitCode $executionResult.ExitCode -OutputText $executionResult.Output -MaxChars 8000
                                        }
                                    }
                                }
                            }
                        }
                    } catch {
                        $safeToolError = Scrub-Secret -Text $_.Exception.Message -Secret $apiKey
                        $toolResultText = 'Error while processing the tool call: ' + $safeToolError + ' The command was not run or its result is incomplete.'
                    }

                    if ($null -eq $toolResultText) {
                        $toolResultText = 'Error: the tool call did not produce a result. The command was not run.'
                    }
                    $toolResultText = Scrub-Secret -Text $toolResultText -Secret $apiKey
                    [void]$history.Add(@{
                        role = 'tool'
                        tool_call_id = $preparedCall['Id']
                        content = $toolResultText
                    })
                }
            }
        }
    } finally {
        Scrub-HistoryFile -KeyToScrub $apiKey

        try {
            Clear-History -ErrorAction SilentlyContinue
        } catch {
        }

        try {
            [Microsoft.PowerShell.PSConsoleReadLine]::ClearHistory()
        } catch {
        }

        Remove-Item Env:AIQS_API_KEY -ErrorAction SilentlyContinue

        try {
            if (-not [Console]::IsOutputRedirected) {
                Clear-Host
            }
        } catch {
        }
    }
}
