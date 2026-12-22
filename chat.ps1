& {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $utf8NoBom = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
    try {
        [Console]::InputEncoding = $utf8NoBom
        [Console]::OutputEncoding = $utf8NoBom
    } catch {
    }

    $apiKey = $null

    function Scrub-HistoryFile {
        param([string]$KeyToScrub)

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

    function Show-CommandList {
        Write-Host 'Commands:'
        Write-Host '  /exit, /quit  - End the chat'
        Write-Host '  /clear        - Clear conversation history'
        Write-Host '  /model        - Show the current model'
        Write-Host '  /model <name> - Switch the model'
        Write-Host '  /help         - Show this help'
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

        Write-Host ''
        Write-Host 'AI Quick Start - Ephemeral Chat' -ForegroundColor Cyan
        Write-Host ('Model:    ' + $model)
        Write-Host ('Base URL: ' + $baseUrl)
        Write-Host 'Commands: /exit, /quit, /clear, /model [name], /help'
        Write-Host ''

        $history = New-Object System.Collections.ArrayList

        while ($true) {
            if ([Console]::IsInputRedirected) {
                $line = [Console]::In.ReadLine()
                if ($null -eq $line) {
                    break
                }
            } else {
                $line = Read-Host 'You'
                if ($null -eq $line) {
                    break
                }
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
                    Write-Host ('Current model: ' + $model)
                } else {
                    $model = $requestedModel.Trim()
                    Write-Host ('Model switched to: ' + $model)
                }
                continue
            }

            [void]$history.Add(@{ role = 'user'; content = $inputText })

            $response = $null
            $reader = $null
            $streamStarted = $false
            $newlinePrinted = $false
            $assistantReply = New-Object System.Text.StringBuilder

            try {
                $messages = @()
                foreach ($entry in $history) {
                    $messages += @{
                        role = [string]$entry['role']
                        content = [string]$entry['content']
                    }
                }

                $requestBody = [ordered]@{
                    model = $model
                    messages = [object[]]$messages
                    stream = $true
                }
                $jsonBody = ConvertTo-Json -InputObject $requestBody -Depth 6 -Compress
                $bodyBytes = $utf8NoBom.GetBytes($jsonBody)

                $endpoint = $baseUrl.TrimEnd('/') + '/chat/completions'
                [System.Net.HttpWebRequest]$request = [System.Net.WebRequest]::Create($endpoint)
                $request.Method = 'POST'
                $request.ContentType = 'application/json; charset=utf-8'
                $request.Headers.Add('Authorization', 'Bearer ' + $apiKey)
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
                $reader = New-Object -TypeName System.IO.StreamReader -ArgumentList @($responseStream, $utf8NoBom)
                $streamStarted = $true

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

                    $contentText = $null
                    try {
                        $eventData = ConvertFrom-Json -InputObject $data
                        if ($null -ne $eventData -and $null -ne $eventData.choices) {
                            $choices = @($eventData.choices)
                            if ($choices.Count -gt 0 -and $null -ne $choices[0]) {
                                $delta = $choices[0].delta
                                if ($null -ne $delta -and $null -ne $delta.content) {
                                    $contentText = [string]$delta.content
                                }
                            }
                        }
                    } catch {
                    }

                    if ($null -ne $contentText -and $contentText.Length -gt 0) {
                        [void]$assistantReply.Append($contentText)
                        Write-Host -NoNewline $contentText
                    }
                }

                Write-Host ''
                $newlinePrinted = $true
                $assistantText = $assistantReply.ToString()
                if ($assistantText.Length -gt 0) {
                    [void]$history.Add(@{ role = 'assistant'; content = $assistantText })
                }
            } catch {
                $caughtError = $_
                if ($streamStarted -and -not $newlinePrinted) {
                    Write-Host ''
                    $newlinePrinted = $true
                }

                $exception = $caughtError.Exception
                if ($exception -is [System.Net.WebException]) {
                    $httpResponse = $exception.Response
                    if ($null -ne $httpResponse) {
                        $errorResponse = $httpResponse
                        $statusCode = ''
                        $statusDescription = ''
                        $errorBody = ''
                        try {
                            $statusCode = [string]([int]$errorResponse.StatusCode)
                            $statusDescription = [string]$errorResponse.StatusDescription
                        } catch {
                        }

                        $errorReader = $null
                        try {
                            $errorStream = $errorResponse.GetResponseStream()
                            if ($null -ne $errorStream) {
                                $errorReader = New-Object -TypeName System.IO.StreamReader -ArgumentList @($errorStream, $utf8NoBom)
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
                                $errorResponse.Close()
                            } catch {
                            }
                        }

                        if ($errorBody.Length -gt 2000) {
                            $errorBody = $errorBody.Substring(0, 2000) + '...[truncated]'
                        }

                        if ($errorBody.Length -gt 0) {
                            Write-Host ('HTTP error ' + $statusCode + ' ' + $statusDescription + ': ' + $errorBody) -ForegroundColor Red
                        } else {
                            Write-Host ('HTTP error ' + $statusCode + ' ' + $statusDescription) -ForegroundColor Red
                        }
                    } else {
                        Write-Host ('Network error: ' + $exception.Message) -ForegroundColor Red
                    }
                } else {
                    Write-Host ('Request error: ' + $exception.Message) -ForegroundColor Red
                }

                if ($history.Count -gt 0) {
                    $lastEntry = $history[$history.Count - 1]
                    if ($null -ne $lastEntry -and $lastEntry['role'] -eq 'user') {
                        $history.RemoveAt($history.Count - 1)
                    }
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
