& {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $utf8NoBom = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
    try {
        [Console]::InputEncoding = $utf8NoBom
        [Console]::OutputEncoding = $utf8NoBom
    } catch {
    }

    $apiKey = $null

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
        Write-Host '  /setup           - Install ChatGPT desktop and configure Codex'
        Write-Host '  /help            - Show this help'
        Write-Host ''
        Write-Host 'Tool commands ask: Run this command? [y/N/a]'
        Write-Host '  y = run once, a = allow all commands for the rest of this session.'
        Write-Host '  Session allow-all is kept across /clear.'
    }

    function Get-WingetPath {
        $command = Get-Command -Name 'winget.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($null -ne $command -and -not [string]::IsNullOrWhiteSpace([string]$command.Source)) {
            return [string]$command.Source
        }

        if (-not [string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
            $candidate = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                return $candidate
            }
        }

        return $null
    }

    function Detect-ChatGptInstalled {
        $wingetPath = Get-WingetPath
        if (-not [string]::IsNullOrWhiteSpace($wingetPath)) {
            try {
                $output = & $wingetPath list --id '9PLM9XGG6VKS' -s 'msstore' 2>&1
                $exitCode = $LASTEXITCODE
                if ($exitCode -eq 0) {
                    $text = ($output | ForEach-Object { [string]$_ }) -join "`n"
                    if ($text -match '9PLM9XGG6VKS' -or $text -match '(?i)ChatGPT|Codex') {
                        return $true
                    }
                }
            } catch {
            }
        }

        try {
            $packages = @(Get-AppxPackage -ErrorAction SilentlyContinue | Where-Object {
                $packageName = [string]$_.Name
                $packageFamily = [string]$_.PackageFamilyName
                ($packageName -match '(?i)ChatGPT|Codex') -or ($packageFamily -match '(?i)ChatGPT|Codex')
            })
            if ($packages.Count -gt 0) {
                return $true
            }
        } catch {
        }

        return $false
    }

    function Invoke-WingetCommand {
        param(
            [string]$WingetPath,
            [string[]]$WingetArguments,
            [AllowNull()][string]$SecretToScrub,
            [int]$TailLines = 20
        )

        $tail = New-Object System.Collections.Queue
        $exitCode = -1
        Write-Host ('Running: winget ' + ($WingetArguments -join ' '))

        try {
            & $WingetPath @WingetArguments 2>&1 | ForEach-Object {
                $line = Scrub-Secret -Text ([string]$_) -Secret $SecretToScrub
                Write-Host $line
                $tail.Enqueue($line)
                while ($tail.Count -gt $TailLines) {
                    [void]$tail.Dequeue()
                }
            }
            if ($null -ne $LASTEXITCODE) {
                $exitCode = [int]$LASTEXITCODE
            }
        } catch {
            $message = Scrub-Secret -Text ('Failed to run winget: ' + $_.Exception.Message) -Secret $SecretToScrub
            Write-Host $message -ForegroundColor Red
            $tail.Enqueue($message)
            while ($tail.Count -gt $TailLines) {
                [void]$tail.Dequeue()
            }
            $exitCode = -1
        }

        return @{
            ExitCode = $exitCode
            Tail = @($tail.ToArray())
        }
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

    function Invoke-SetupFlow {
        param(
            [string]$KeyToStore,
            [bool]$DryRun,
            [System.Text.Encoding]$Utf8
        )

        $userProfile = $env:USERPROFILE
        if ([string]::IsNullOrWhiteSpace($userProfile)) {
            $userProfile = $HOME
        }
        if ([string]::IsNullOrWhiteSpace($userProfile)) {
            $userProfile = [Environment]::GetFolderPath('UserProfile')
        }
        if ([string]::IsNullOrWhiteSpace($userProfile)) {
            $message = 'Setup failed: USERPROFILE is not available.'
            Write-Host $message -ForegroundColor Red
            return $message
        }

        $codexDir = Join-Path $userProfile '.codex'
        $configPath = Join-Path $codexDir 'config.toml'
        $catalogPath = Join-Path $codexDir 'newapi-models.json'
        $catalogUrl = 'https://raw.githubusercontent.com/agents-group/ai-quick-start/main/newapi-models.json'
        $wingetPath = Get-WingetPath
        $wingetAvailable = -not [string]::IsNullOrWhiteSpace($wingetPath)
        $installed = Detect-ChatGptInstalled

        Write-Host ''
        Write-Host 'Setup plan:' -ForegroundColor Cyan
        Write-Host '  1. Check whether winget is available.'
        if (-not $wingetAvailable) {
            Write-Host '  2. winget is unavailable; app installation will be skipped and config-only setup offered.'
        } elseif ($installed) {
            Write-Host '  2. ChatGPT desktop is already installed; optionally reinstall it with winget.'
        } else {
            Write-Host '  2. Install ChatGPT desktop from Microsoft Store with winget if missing.'
        }
        Write-Host '  3. Back up any existing ~/.codex/config.toml, download the model catalog,'
        Write-Host '     and write ~/.codex/config.toml with your API key.'
        Write-Host '  4. Explain how to finish setup in ChatGPT desktop (Codex).'
        if ($DryRun) {
            Write-Host 'Dry-run mode: no changes will be made.' -ForegroundColor Yellow
        }

        if (-not (Read-YesNo -Prompt 'Continue with setup?')) {
            Write-Host 'Setup cancelled. No changes were made.'
            return $null
        }

        $summaryParts = New-Object System.Collections.ArrayList

        if (-not $wingetAvailable) {
            Write-Host 'winget was not found. Install "App Installer" from the Microsoft Store, then run /setup again.' -ForegroundColor Yellow
            [void]$summaryParts.Add('winget was not found; app installation was skipped.')
            if ($DryRun) {
                Write-Host '[dry-run] Would ask: Configure API key only? [y/N]'
                Write-Host '[dry-run] If yes, would continue with configuration steps 3-4 only.'
                [void]$summaryParts.Add('Dry run: config-only setup would be offered.')
            } else {
                if (-not (Read-YesNo -Prompt 'Configure API key only?')) {
                    [void]$summaryParts.Add('Config-only setup was declined.')
                    return ($summaryParts -join ' ')
                }
                [void]$summaryParts.Add('Config-only setup was selected.')
            }
        } else {
            $installArgs = @('install', '--id', '9PLM9XGG6VKS', '-s', 'msstore', '--accept-source-agreements', '--accept-package-agreements')
            $uninstallArgs = @('uninstall', '--id', '9PLM9XGG6VKS', '-s', 'msstore', '--accept-source-agreements')

            if (-not $installed) {
                if ($DryRun) {
                    Write-Host ('[dry-run] Would run: winget ' + ($installArgs -join ' '))
                    [void]$summaryParts.Add('Dry run: would install ChatGPT desktop with winget.')
                } else {
                    $installResult = Invoke-WingetCommand -WingetPath $wingetPath -WingetArguments $installArgs -SecretToScrub $KeyToStore
                    Write-Host ('winget install exit code: ' + $installResult.ExitCode)
                    if ($installResult.ExitCode -ne 0) {
                        Write-Host 'winget install failed. Output tail:' -ForegroundColor Yellow
                        foreach ($line in $installResult.Tail) {
                            Write-Host $line
                        }
                        [void]$summaryParts.Add('ChatGPT desktop install failed with exit code ' + $installResult.ExitCode + '.')
                        if (-not (Read-YesNo -Prompt 'Continue to API key configuration anyway?')) {
                            [void]$summaryParts.Add('Config step was declined after install failure.')
                            return ($summaryParts -join ' ')
                        }
                        [void]$summaryParts.Add('Continued to configuration after install failure as requested.')
                    } else {
                        [void]$summaryParts.Add('ChatGPT desktop install completed with exit code 0.')
                    }
                }
            } else {
                Write-Host 'ChatGPT desktop is already installed.'
                if ($DryRun) {
                    Write-Host '[dry-run] Would ask: Reinstall (uninstall then install)? [y/N]'
                    Write-Host ('[dry-run] If yes, would run: winget ' + ($uninstallArgs -join ' '))
                    Write-Host ('[dry-run] If yes, would run: winget ' + ($installArgs -join ' '))
                    [void]$summaryParts.Add('Dry run: reinstall was not run.')
                } elseif (Read-YesNo -Prompt 'Reinstall (uninstall then install)?') {
                    $uninstallResult = Invoke-WingetCommand -WingetPath $wingetPath -WingetArguments $uninstallArgs -SecretToScrub $KeyToStore
                    Write-Host ('winget uninstall exit code: ' + $uninstallResult.ExitCode)
                    if ($uninstallResult.ExitCode -ne 0) {
                        Write-Host 'winget uninstall failed. Output tail:' -ForegroundColor Yellow
                        foreach ($line in $uninstallResult.Tail) {
                            Write-Host $line
                        }
                        [void]$summaryParts.Add('ChatGPT desktop uninstall failed with exit code ' + $uninstallResult.ExitCode + '.')
                        if (-not (Read-YesNo -Prompt 'Continue to API key configuration anyway?')) {
                            [void]$summaryParts.Add('Config step was declined after uninstall failure.')
                            return ($summaryParts -join ' ')
                        }
                        [void]$summaryParts.Add('Continued to configuration after uninstall failure as requested.')
                    } else {
                        [void]$summaryParts.Add('ChatGPT desktop uninstall completed with exit code 0.')
                        $installResult = Invoke-WingetCommand -WingetPath $wingetPath -WingetArguments $installArgs -SecretToScrub $KeyToStore
                        Write-Host ('winget install exit code: ' + $installResult.ExitCode)
                        if ($installResult.ExitCode -ne 0) {
                            Write-Host 'winget install failed. Output tail:' -ForegroundColor Yellow
                            foreach ($line in $installResult.Tail) {
                                Write-Host $line
                            }
                            [void]$summaryParts.Add('ChatGPT desktop reinstall failed with exit code ' + $installResult.ExitCode + '.')
                            if (-not (Read-YesNo -Prompt 'Continue to API key configuration anyway?')) {
                                [void]$summaryParts.Add('Config step was declined after reinstall failure.')
                                return ($summaryParts -join ' ')
                            }
                            [void]$summaryParts.Add('Continued to configuration after reinstall failure as requested.')
                        } else {
                            [void]$summaryParts.Add('ChatGPT desktop reinstall completed with exit code 0.')
                        }
                    }
                } else {
                    Write-Host 'Skipping reinstall.'
                    [void]$summaryParts.Add('Reinstall was skipped.')
                }
            }
        }

        Write-Host ''
        Write-Host 'Configuring Codex...'

        if ($DryRun) {
            Write-Host ('[dry-run] Would ensure directory exists: ' + $codexDir)
            if (Test-Path -LiteralPath $configPath -PathType Leaf) {
                $backupName = 'config.toml.bak-aiqs-' + (Get-Date -Format 'yyyyMMddHHmmss')
                $backupPath = Join-Path $codexDir $backupName
                Write-Host ('[dry-run] Would back up existing config to: ' + $backupPath)
            } else {
                Write-Host '[dry-run] No existing config.toml would need a backup.'
            }
            Write-Host ('[dry-run] Would download: ' + $catalogUrl)
            Write-Host ('[dry-run] Destination: ' + $catalogPath)
            $redactedConfig = Build-CodexConfigText -IncludeCatalog $true -KeyValue '[redacted]'
            Write-Host '[dry-run] Would write config.toml (UTF-8 without BOM):'
            Write-Host $redactedConfig
            Write-Host '[dry-run] If the catalog download failed, the model_catalog_json line would be omitted.'
            Write-Host '[dry-run] Would tell you to open ChatGPT, sign in, switch to Codex, and fully restart the app.'
            Write-Host '[dry-run] The API key would be stored in ~/.codex/config.toml.'
            [void]$summaryParts.Add('Dry run completed; no install, file, or environment changes were made.')
            return ($summaryParts -join ' ')
        }

        try {
            if (-not (Test-Path -LiteralPath $codexDir -PathType Container)) {
                New-Item -ItemType Directory -Path $codexDir -Force -ErrorAction Stop | Out-Null
                Write-Host ('Created directory: ' + $codexDir)
            }

            if (Test-Path -LiteralPath $configPath -PathType Leaf) {
                $backupName = 'config.toml.bak-aiqs-' + (Get-Date -Format 'yyyyMMddHHmmss')
                $backupPath = Join-Path $codexDir $backupName
                Copy-Item -LiteralPath $configPath -Destination $backupPath -Force -ErrorAction Stop | Out-Null
                Write-Host ('Existing config backed up to: ' + $backupName)
                [void]$summaryParts.Add('Backed up existing config to ' + $backupName + '.')
            }
        } catch {
            $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
            Write-Host ('Config directory or backup failed: ' + $safeMessage) -ForegroundColor Red
            [void]$summaryParts.Add('Config directory or backup failed: ' + $safeMessage)
            return ($summaryParts -join ' ')
        }

        $catalogExistedBefore = Test-Path -LiteralPath $catalogPath -PathType Leaf
        $catalogDownloaded = $false
        try {
            Invoke-WebRequest -Uri $catalogUrl -UseBasicParsing -OutFile $catalogPath -ErrorAction Stop | Out-Null
            $catalogDownloaded = $true
            Write-Host ('Model catalog downloaded to: ' + $catalogPath)
            [void]$summaryParts.Add('Downloaded the model catalog to ~/.codex/newapi-models.json.')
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
            [void]$summaryParts.Add('Model catalog download failed: ' + $safeMessage)
        }

        try {
            $configText = Build-CodexConfigText -IncludeCatalog $catalogDownloaded -KeyValue $KeyToStore
            [System.IO.File]::WriteAllText($configPath, $configText, $Utf8)
            Write-Host ('Wrote config: ' + $configPath)
            if ($catalogDownloaded) {
                [void]$summaryParts.Add('Wrote ~/.codex/config.toml with model_catalog_json.')
            } else {
                [void]$summaryParts.Add('Wrote ~/.codex/config.toml without model_catalog_json.')
            }
        } catch {
            $safeMessage = Scrub-Secret -Text $_.Exception.Message -Secret $KeyToStore
            Write-Host ('Config write failed: ' + $safeMessage) -ForegroundColor Red
            [void]$summaryParts.Add('Config write failed: ' + $safeMessage)
            return ($summaryParts -join ' ')
        }

        Write-Host ''
        Write-Host 'Setup complete. Open the ChatGPT app, sign in, and switch to Codex.'
        Write-Host 'The config takes effect after fully restarting the app.'
        Write-Host 'The API key is stored in ~/.codex/config.toml.'
        [void]$summaryParts.Add('Told user to open ChatGPT, sign in, switch to Codex, and fully restart the app.')
        [void]$summaryParts.Add('The API key is stored in ~/.codex/config.toml.')

        return ($summaryParts -join ' ')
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
            'Prefer winget and official installers. ' +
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
        $runSetup = $false

        if ($forceSetup) {
            $runSetup = $true
        } elseif (-not [Console]::IsInputRedirected) {
            if (Detect-ChatGptInstalled) {
                Write-Host 'ChatGPT desktop (Codex) detected.'
            } else {
                Write-Host 'ChatGPT desktop (Codex) not detected. Install it and configure the API key now?'
                Write-Host 'This installs the app, writes ~/.codex/config.toml and downloads a model catalog (intentional, persistent). [y/N]'
                $startupAnswer = Read-Host 'Install and configure now? [y/N]'
                if ($null -ne $startupAnswer -and $startupAnswer.Trim() -ieq 'y') {
                    $runSetup = $true
                }
            }
        }

        if ($runSetup) {
            $setupSummary = Invoke-SetupFlow -KeyToStore $apiKey -DryRun $setupDryRun -Utf8 $utf8NoBom
            if (-not [string]::IsNullOrWhiteSpace($setupSummary)) {
                $safeSummary = Scrub-Secret -Text $setupSummary -Secret $apiKey
                [void]$history.Add(@{ role = 'system'; content = ('Setup result: ' + $safeSummary) })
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
                $setupSummary = Invoke-SetupFlow -KeyToStore $apiKey -DryRun $setupDryRun -Utf8 $utf8NoBom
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
