# AI Quick Start - Windows setup and chat
# ASCII-only source; compatible with Windows PowerShell 5.1.

$scriptFileMode = $false
try {
    if ($null -ne $MyInvocation -and $null -ne $MyInvocation.MyCommand) {
        if ($MyInvocation.MyCommand.CommandType -eq [System.Management.Automation.CommandTypes]::ExternalScript -and
            -not [string]::IsNullOrWhiteSpace($MyInvocation.MyCommand.Path)) {
            $scriptFileMode = $true
        }
    }
} catch {
    $scriptFileMode = $false
}

$isDryRun = ([string]$env:AIQS_DRYRUN -eq '1')
$isNonInteractive = ([string]$env:AIQS_NONINTERACTIVE -eq '1')
$elevationAttempted = [string]$env:AIQS_ELEVATION_ATTEMPTED
$apiKey = [string]$env:AIQS_API_KEY
$tsAuthKey = [string]$env:AIQS_TS_AUTHKEY
$exitCode = 0
$worker = $null
$context = $null
$innerScript = $null
$innerLines = $null
$encodedCommand = $null
$launchArguments = $null
$escapedApiKey = $null
$escapedTsAuthKey = $null

$canonicalScriptUrl = 'https://raw.githubusercontent.com/agents-group/ai-quick-start/main/setup.ps1'
$chatEndpoint = 'https://newapi.dapeng.uno/v1/chat/completions'
$chatModel = 'workbuddy/deepseek-v4.1-flash'
$museKeyPath = 'C:\ProgramData\ssh\administrators_authorized_keys'

function Remove-AiqsEnvSecrets {
    try {
        [Environment]::SetEnvironmentVariable('AIQS_API_KEY', $null, 'Process')
    } catch {
    }
    try {
        [Environment]::SetEnvironmentVariable('AIQS_TS_AUTHKEY', $null, 'Process')
    } catch {
    }
}

function Get-AiqsRedactedText {
    param(
        [AllowNull()][string]$Text,
        [object[]]$Secrets = @()
    )

    if ($null -eq $Text) {
        return ''
    }

    $result = $Text
    if ($null -ne $Secrets) {
        foreach ($secretValue in $Secrets) {
            $secret = [string]$secretValue
            if (-not [string]::IsNullOrEmpty($secret)) {
                $result = $result.Replace($secret, '[redacted]')
            }
        }
    }
    return $result
}

function Test-AiqsIsAdministrator {
    try {
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList @($identity)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch {
        return $false
    }
}

function Get-AiqsStateMarker {
    param([string]$StepState)

    switch ($StepState) {
        'done' { return '[OK]' }
        'failed' { return '[X]' }
        'running' { return '[>]' }
        'skipped' { return '[-]' }
        default { return '[ ]' }
    }
}

function New-AiqsState {
    $steps = New-Object System.Collections.ArrayList
    [void]$steps.Add(@{ name = 'Administrator rights'; state = 'pending'; detail = 'Pending' })
    [void]$steps.Add(@{ name = 'Install Tailscale'; state = 'pending'; detail = 'Pending' })
    [void]$steps.Add(@{ name = 'Join tailnet'; state = 'pending'; detail = 'Pending' })
    [void]$steps.Add(@{ name = 'Install/start OpenSSH Server'; state = 'pending'; detail = 'Pending' })
    [void]$steps.Add(@{ name = 'Add Muse SSH public key'; state = 'pending'; detail = 'Pending' })
    [void]$steps.Add(@{ name = 'Connection summary'; state = 'pending'; detail = 'Pending' })

    $summary = @{
        hostname = ''
        username = ''
        userDisplay = ''
        tailscaleIp = ''
        sshdStatus = ''
        sshdStartup = ''
        keyPresent = $false
        keyPath = $museKeyPath
        block = ''
    }

    $state = [hashtable]::Synchronized(@{
        sync = (New-Object -TypeName System.Object)
        steps = $steps.ToArray()
        summary = $summary
        complete = $false
        success = $false
        version = 0
        error = ''
    })
    return $state
}

function Get-AiqsSnapshot {
    param([object]$State)

    $sync = $State['sync']
    [System.Threading.Monitor]::Enter($sync)
    try {
        $stepsCopy = New-Object System.Collections.ArrayList
        foreach ($step in $State['steps']) {
            [void]$stepsCopy.Add(@{
                name = [string]$step['name']
                state = [string]$step['state']
                detail = [string]$step['detail']
            })
        }

        $summaryCopy = @{}
        foreach ($key in $State['summary'].Keys) {
            $summaryCopy[$key] = $State['summary'][$key]
        }

        return @{
            steps = $stepsCopy.ToArray()
            summary = $summaryCopy
            complete = [bool]$State['complete']
            success = [bool]$State['success']
            version = [int]$State['version']
            error = [string]$State['error']
        }
    } finally {
        [System.Threading.Monitor]::Exit($sync)
    }
}

function Set-AiqsStateAborted {
    param(
        [object]$State,
        [string]$Message,
        [object[]]$Secrets = @()
    )

    $safeMessage = Get-AiqsRedactedText -Text $Message -Secrets $Secrets
    $safeMessage = [regex]::Replace($safeMessage, '\r?\n', ' ')
    if ($safeMessage.Length -gt 400) {
        $safeMessage = $safeMessage.Substring(0, 400)
    }

    $sync = $State['sync']
    [System.Threading.Monitor]::Enter($sync)
    try {
        if (-not [bool]$State['complete']) {
            for ($index = 0; $index -lt $State['steps'].Length; $index++) {
                $step = $State['steps'][$index]
                if ($step['state'] -eq 'pending' -or $step['state'] -eq 'running') {
                    $step['state'] = 'failed'
                    $step['detail'] = $safeMessage
                }
            }

            $hostName = [string]$env:COMPUTERNAME
            if ([string]::IsNullOrWhiteSpace($hostName)) {
                try {
                    $hostName = [Net.Dns]::GetHostName()
                } catch {
                    $hostName = 'unknown'
                }
            }
            $userName = [string]$env:USERNAME
            if ([string]::IsNullOrWhiteSpace($userName)) {
                $userName = 'user'
            }

            $blockLines = @(
                'AI Quick Start - Connection Summary',
                ('Hostname: ' + $hostName),
                ('User: ' + $userName),
                'Tailscale IPv4: unavailable',
                'sshd: unknown / unknown',
                'Muse key: unknown (administrators_authorized_keys)',
                'SSH: unavailable',
                ('Setup error: ' + $safeMessage),
                'Note: administrators_authorized_keys applies only to administrator-group accounts.'
            )
            $State['summary']['hostname'] = $hostName
            $State['summary']['username'] = $userName
            $State['summary']['userDisplay'] = $userName
            $State['summary']['tailscaleIp'] = ''
            $State['summary']['sshdStatus'] = 'unknown'
            $State['summary']['sshdStartup'] = 'unknown'
            $State['summary']['keyPresent'] = $false
            $State['summary']['block'] = ($blockLines -join [Environment]::NewLine)
            $State['error'] = $safeMessage
            $State['success'] = $false
            $State['complete'] = $true
            $State['version'] = [int]$State['version'] + 1
        }
    } finally {
        [System.Threading.Monitor]::Exit($sync)
    }
}

function Complete-AiqsWorker {
    param(
        [hashtable]$Worker,
        [object[]]$Secrets = @()
    )

    if ($null -eq $Worker -or [bool]$Worker['Ended']) {
        return ''
    }

    $errorText = ''
    try {
        [void]$Worker['PowerShell'].EndInvoke($Worker['Handle'])
    } catch {
        $errorText = Get-AiqsRedactedText -Text $_.Exception.Message -Secrets $Secrets
    }

    try {
        if ($Worker['PowerShell'].Streams.Error.Count -gt 0 -and [string]::IsNullOrWhiteSpace($errorText)) {
            $firstError = [string]$Worker['PowerShell'].Streams.Error[0]
            $errorText = Get-AiqsRedactedText -Text $firstError -Secrets $Secrets
        }
    } catch {
    }

    $Worker['Ended'] = $true
    return $errorText
}

function Wait-AiqsWorkerCompletion {
    param(
        [hashtable]$Worker,
        [int]$TimeoutMs = 5000,
        [object[]]$Secrets = @()
    )

    if ($null -eq $Worker -or [bool]$Worker['Ended']) {
        return
    }
    try {
        if ($null -ne $Worker['Handle'] -and -not $Worker['Handle'].IsCompleted) {
            [void]$Worker['Handle'].AsyncWaitHandle.WaitOne($TimeoutMs)
        }
    } catch {
    }
    if ($null -ne $Worker['Handle'] -and $Worker['Handle'].IsCompleted) {
        [void](Complete-AiqsWorker -Worker $Worker -Secrets $Secrets)
    }
}

function Stop-AiqsWorker {
    param(
        [hashtable]$Worker,
        [object[]]$Secrets = @()
    )

    if ($null -eq $Worker) {
        return
    }

    try {
        if (-not [bool]$Worker['Ended']) {
            if ($null -ne $Worker['Handle'] -and $Worker['Handle'].IsCompleted) {
                [void](Complete-AiqsWorker -Worker $Worker -Secrets $Secrets)
            } else {
                try {
                    $Worker['PowerShell'].Stop()
                } catch {
                }
                $Worker['Ended'] = $true
            }
        }
    } catch {
    }

    try {
        if ($null -ne $Worker['PowerShell']) {
            $Worker['PowerShell'].Dispose()
        }
    } catch {
    }
    try {
        if ($null -ne $Worker['Runspace']) {
            if ($Worker['Runspace'].RunspaceStateInfo.State -ne [System.Management.Automation.Runspaces.RunspaceState]::Closed) {
                $Worker['Runspace'].Close()
            }
        }
    } catch {
    }
    try {
        if ($null -ne $Worker['Runspace']) {
            $Worker['Runspace'].Dispose()
        }
    } catch {
    }
}

function Sync-AiqsWorkerState {
    param(
        [object]$State,
        [hashtable]$Worker,
        [object[]]$Secrets = @()
    )

    if ($null -eq $Worker -or [bool]$Worker['Ended']) {
        return
    }
    if ($null -eq $Worker['Handle'] -or -not $Worker['Handle'].IsCompleted) {
        return
    }

    $workerError = Complete-AiqsWorker -Worker $Worker -Secrets $Secrets
    $snapshot = Get-AiqsSnapshot -State $State
    if (-not $snapshot.complete) {
        $message = $workerError
        if ([string]::IsNullOrWhiteSpace($message)) {
            $message = 'Setup background worker ended unexpectedly.'
        }
        Set-AiqsStateAborted -State $State -Message $message -Secrets $Secrets
    }
}

function Start-AiqsSetupWorker {
    param(
        [object]$State,
        [string]$ApiKey,
        [string]$TsAuthKey,
        [bool]$DryRun,
        [bool]$NonInteractive,
        [bool]$AlreadyCheckedAdmin
    )

    $rawDefinition = [string](Get-Command -Name Invoke-AiqsSetupWorker -CommandType Function -ErrorAction Stop).Definition
    $trimmedDefinition = $rawDefinition.TrimStart()
    if ($trimmedDefinition.StartsWith('function ', [System.StringComparison]::OrdinalIgnoreCase)) {
        $functionText = $rawDefinition
    } else {
        $functionText = "function Invoke-AiqsSetupWorker {`n" + $rawDefinition + "`n}"
    }
    $invokeLine = 'Invoke-AiqsSetupWorker -State $args[0] -ApiKey ([string]$args[1]) -TsAuthKey ([string]$args[2]) -DryRun ($args[3] -eq 1) -NonInteractive ($args[4] -eq 1) -AlreadyCheckedAdmin ($args[5] -eq 1)'
    $runner = $functionText + "`n" + $invokeLine

    $runspace = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
    $runspace.Open()

    try {
        $powerShell = [System.Management.Automation.PowerShell]::Create()
        $powerShell.Runspace = $runspace
        [void]$powerShell.AddScript($runner)
        [void]$powerShell.AddArgument($State)
        [void]$powerShell.AddArgument([string]$ApiKey)
        [void]$powerShell.AddArgument([string]$TsAuthKey)
        if ($DryRun) {
            [void]$powerShell.AddArgument(1)
        } else {
            [void]$powerShell.AddArgument(0)
        }
        if ($NonInteractive) {
            [void]$powerShell.AddArgument(1)
        } else {
            [void]$powerShell.AddArgument(0)
        }
        if ($AlreadyCheckedAdmin) {
            [void]$powerShell.AddArgument(1)
        } else {
            [void]$powerShell.AddArgument(0)
        }

        $handle = $powerShell.BeginInvoke()
        return @{
            PowerShell = $powerShell
            Runspace = $runspace
            Handle = $handle
            Ended = $false
        }
    } catch {
        try {
            $runspace.Dispose()
        } catch {
        }
        throw
    }
}

function Scrub-AiqsHistoryFile {
    param([object[]]$Secrets = @())

    try {
        $historyPath = ''
        $readLineCommand = Get-Command -Name Get-PSReadLineOption -ErrorAction SilentlyContinue
        if ($null -ne $readLineCommand) {
            try {
                $historyPath = [string](Get-PSReadLineOption -ErrorAction Stop).HistorySavePath
            } catch {
                $historyPath = ''
            }
        }

        if ([string]::IsNullOrWhiteSpace($historyPath)) {
            $appData = [string]$env:APPDATA
            if (-not [string]::IsNullOrWhiteSpace($appData)) {
                $historyPath = Join-Path $appData 'Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt'
            }
        }
        if ([string]::IsNullOrWhiteSpace($historyPath) -or -not (Test-Path -LiteralPath $historyPath -PathType Leaf)) {
            return
        }

        $bytes = [System.IO.File]::ReadAllBytes($historyPath)
        $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
        $offset = 0
        if ($hasBom) {
            $offset = 3
        }

        $encoding = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false, $false)
        $text = ''
        if ($bytes.Length -gt $offset) {
            $text = $encoding.GetString($bytes, $offset, $bytes.Length - $offset)
        }

        $kept = New-Object System.Text.StringBuilder
        $removed = $false
        $position = 0

        while ($position -lt $text.Length) {
            $lineEnd = $position
            while ($lineEnd -lt $text.Length -and $text[$lineEnd] -ne "`r" -and $text[$lineEnd] -ne "`n") {
                $lineEnd++
            }

            $line = $text.Substring($position, $lineEnd - $position)
            $nextPosition = $lineEnd
            if ($nextPosition -lt $text.Length) {
                if ($text[$nextPosition] -eq "`r") {
                    $nextPosition++
                    if ($nextPosition -lt $text.Length -and $text[$nextPosition] -eq "`n") {
                        $nextPosition++
                    }
                } elseif ($text[$nextPosition] -eq "`n") {
                    $nextPosition++
                }
            }

            $shouldScrub = $false
            if ($line.IndexOf('AIQS_API_KEY', [System.StringComparison]::Ordinal) -ge 0) {
                $shouldScrub = $true
            } elseif ($line.IndexOf('AIQS_TS_AUTHKEY', [System.StringComparison]::Ordinal) -ge 0) {
                $shouldScrub = $true
            } else {
                foreach ($secretValue in $Secrets) {
                    $secret = [string]$secretValue
                    if (-not [string]::IsNullOrEmpty($secret) -and
                        $line.IndexOf($secret, [System.StringComparison]::Ordinal) -ge 0) {
                        $shouldScrub = $true
                        break
                    }
                }
            }

            if ($shouldScrub) {
                $removed = $true
            } else {
                [void]$kept.Append($text.Substring($position, $nextPosition - $position))
            }

            $position = $nextPosition
            if ($nextPosition -eq $lineEnd -and $lineEnd -eq $text.Length) {
                break
            }
        }

        if ($removed) {
            $outputEncoding = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
            $outputBytes = $outputEncoding.GetBytes($kept.ToString())
            if ($hasBom) {
                $combined = [Array]::CreateInstance([byte], ($outputBytes.Length + 3))
                $combined[0] = 0xEF
                $combined[1] = 0xBB
                $combined[2] = 0xBF
                [Array]::Copy($outputBytes, 0, $combined, 3, $outputBytes.Length)
                [System.IO.File]::WriteAllBytes($historyPath, $combined)
            } else {
                [System.IO.File]::WriteAllBytes($historyPath, $outputBytes)
            }
        }
    } catch {
    }
}

function Invoke-AiqsSetupWorker {
    param(
        [object]$State,
        [string]$ApiKey,
        [string]$TsAuthKey,
        [bool]$DryRun,
        [bool]$NonInteractive,
        [bool]$AlreadyCheckedAdmin
    )

    $ProgressPreference = 'SilentlyContinue'
    $keyPath = 'C:\ProgramData\ssh\administrators_authorized_keys'
    $museType = 'ssh-ed25519'
    $museBody = 'AAAAC3NzaC1lZDI1NTE5AAAAIMj527RYGI1iVIgwGQh2ScjtllP1KAbTICc3uREvh8I9'
    $museLine = 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMj527RYGI1iVIgwGQh2ScjtllP1KAbTICc3uREvh8I9 muse-miku'
    $tailscaleExe = $null
    $tailscaleIp = ''
    $tailscaleHost = ''
    $tailscaleStepOk = $false
    $joinStepOk = $false
    $sshStepOk = $false
    $keyStepOk = $false
    $isAdmin = $false

    function Protect-SecretText {
        param([AllowNull()][string]$Text)

        if ($null -eq $Text) {
            return ''
        }
        $result = $Text
        foreach ($secretValue in @($ApiKey, $TsAuthKey)) {
            $secret = [string]$secretValue
            if (-not [string]::IsNullOrEmpty($secret)) {
                $result = $result.Replace($secret, '[redacted]')
            }
        }
        return $result
    }

    function Short-Text {
        param([AllowNull()][string]$Text, [int]$MaxLength)

        $value = Protect-SecretText -Text $Text
        $value = [regex]::Replace($value, '\r?\n', ' ')
        if ($value.Length -gt $MaxLength) {
            return $value.Substring(0, $MaxLength) + '...'
        }
        return $value
    }

    function Set-Step {
        param([int]$Index, [string]$NewState, [string]$Detail)

        $sync = $State['sync']
        [System.Threading.Monitor]::Enter($sync)
        try {
            $safeDetail = $Detail
            if (-not $DryRun) {
                $safeDetail = Protect-SecretText -Text $Detail
            }
            $State['steps'][$Index]['state'] = $NewState
            $State['steps'][$Index]['detail'] = $safeDetail
            $State['version'] = [int]$State['version'] + 1
        } finally {
            [System.Threading.Monitor]::Exit($sync)
        }
    }

    function Set-Summary {
        param([hashtable]$Values)

        $sync = $State['sync']
        [System.Threading.Monitor]::Enter($sync)
        try {
            foreach ($key in $Values.Keys) {
                $State['summary'][$key] = $Values[$key]
            }
            $State['version'] = [int]$State['version'] + 1
        } finally {
            [System.Threading.Monitor]::Exit($sync)
        }
    }

    function Complete-Setup {
        param([bool]$Success, [string]$ErrorMessage = '')

        $sync = $State['sync']
        [System.Threading.Monitor]::Enter($sync)
        try {
            $State['success'] = $Success
            if ($DryRun) {
                $State['error'] = $ErrorMessage
            } else {
                $State['error'] = Protect-SecretText -Text $ErrorMessage
            }
            $State['complete'] = $true
            $State['version'] = [int]$State['version'] + 1
        } finally {
            [System.Threading.Monitor]::Exit($sync)
        }
    }

    function Test-Admin {
        try {
            $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
            $principal = New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList @($identity)
            return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        } catch {
            return $false
        }
    }

    function Invoke-ProcessCapture {
        param(
            [string]$FilePath,
            [string]$Arguments,
            [int]$TimeoutMs = 60000
        )

        $startInfo = New-Object System.Diagnostics.ProcessStartInfo
        $startInfo.FileName = $FilePath
        $startInfo.Arguments = $Arguments
        $startInfo.UseShellExecute = $false
        $startInfo.CreateNoWindow = $true
        $startInfo.RedirectStandardOutput = $true
        $startInfo.RedirectStandardError = $true
        try {
            $utf8 = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
            $startInfo.StandardOutputEncoding = $utf8
            $startInfo.StandardErrorEncoding = $utf8
        } catch {
        }

        $process = New-Object System.Diagnostics.Process
        $process.StartInfo = $startInfo
        $started = $false
        try {
            $started = $process.Start()
            $outputTask = $process.StandardOutput.ReadToEndAsync()
            $errorTask = $process.StandardError.ReadToEndAsync()
            $exited = $process.WaitForExit($TimeoutMs)
            if (-not $exited) {
                try {
                    $process.Kill()
                } catch {
                }
                try {
                    [void]$process.WaitForExit(5000)
                } catch {
                }
            }

            $stdout = ''
            $stderr = ''
            try {
                $stdout = $outputTask.GetAwaiter().GetResult()
            } catch {
                $stdout = ''
            }
            try {
                $stderr = $errorTask.GetAwaiter().GetResult()
            } catch {
                $stderr = ''
            }

            $exit = -1
            if ($exited) {
                $exit = $process.ExitCode
            }

            return [pscustomobject]@{
                ExitCode = $exit
                StdOut = $stdout
                StdErr = $stderr
                TimedOut = (-not $exited)
            }
        } catch {
            return [pscustomobject]@{
                ExitCode = -1
                StdOut = ''
                StdErr = Protect-SecretText -Text $_.Exception.Message
                TimedOut = $false
            }
        } finally {
            if ($started) {
                try {
                    $process.Dispose()
                } catch {
                }
            }
        }
    }

    function Test-TailscaleIPv4 {
        param([string]$Address)

        if ([string]::IsNullOrWhiteSpace($Address)) {
            return $false
        }
        $parts = $Address.Split('.')
        if ($parts.Length -ne 4) {
            return $false
        }
        $numbers = @()
        foreach ($part in $parts) {
            $number = 0
            if (-not [int]::TryParse($part, [ref]$number) -or $number -lt 0 -or $number -gt 255) {
                return $false
            }
            $numbers += $number
        }
        return ($numbers[0] -eq 100 -and $numbers[1] -ge 64 -and $numbers[1] -le 127)
    }

    function Find-TailscaleExe {
        $command = Get-Command -Name tailscale -ErrorAction SilentlyContinue
        if ($null -ne $command) {
            $commandPath = ''
            try {
                $commandPath = [string]$command.Path
            } catch {
                $commandPath = ''
            }
            if (-not [string]::IsNullOrWhiteSpace($commandPath) -and (Test-Path -LiteralPath $commandPath -PathType Leaf)) {
                return $commandPath
            }
        }

        $candidates = New-Object System.Collections.ArrayList
        if (-not [string]::IsNullOrWhiteSpace([string]$env:ProgramFiles)) {
            [void]$candidates.Add((Join-Path ([string]$env:ProgramFiles) 'Tailscale\tailscale.exe'))
        }
        $programFilesX86 = [string]${env:ProgramFiles(x86)}
        if (-not [string]::IsNullOrWhiteSpace($programFilesX86)) {
            [void]$candidates.Add((Join-Path $programFilesX86 'Tailscale\tailscale.exe'))
        }
        foreach ($candidate in $candidates) {
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                return $candidate
            }
        }
        return ''
    }

    function Get-TailscaleVersion {
        param([string]$ExePath)

        $result = Invoke-ProcessCapture -FilePath $ExePath -Arguments 'version' -TimeoutMs 15000
        if ($result.TimedOut) {
            return @{ Ok = $false; Version = ''; Error = 'version check timed out' }
        }
        if ($result.ExitCode -ne 0) {
            $message = Short-Text -Text (($result.StdErr + ' ' + $result.StdOut).Trim()) -MaxLength 240
            if ([string]::IsNullOrWhiteSpace($message)) {
                $message = 'exit code ' + $result.ExitCode
            }
            return @{ Ok = $false; Version = ''; Error = $message }
        }
        $lines = [regex]::Split([string]$result.StdOut, "\r\n|\n|\r")
        foreach ($line in $lines) {
            if (-not [string]::IsNullOrWhiteSpace($line)) {
                return @{ Ok = $true; Version = $line.Trim(); Error = '' }
            }
        }
        return @{ Ok = $false; Version = ''; Error = 'empty version output' }
    }

    function Get-TailscaleArchitecture {
        $architecture = [string]$env:PROCESSOR_ARCHITEW6432
        if ([string]::IsNullOrWhiteSpace($architecture)) {
            $architecture = [string]$env:PROCESSOR_ARCHITECTURE
        }
        switch ($architecture.ToUpperInvariant()) {
            'AMD64' { return 'amd64' }
            'ARM64' { return 'arm64' }
            'X86' { return 'x86' }
            default { throw ('Unsupported processor architecture: ' + $architecture) }
        }
    }

    function Download-TailscaleMsi {
        param([string]$Url, [string]$Destination)

        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        } catch {
        }

        for ($attempt = 1; $attempt -le 3; $attempt++) {
            $response = $null
            $bodyStream = $null
            $fileStream = $null
            try {
                if (Test-Path -LiteralPath $Destination) {
                    Remove-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue
                }

                Set-Step 1 'running' ("Downloading Tailscale MSI (attempt $attempt of 3)...")
                [Net.HttpWebRequest]$request = [Net.WebRequest]::Create($Url)
                $request.Method = 'GET'
                $request.Timeout = 30000
                $request.ReadWriteTimeout = 30000
                $request.AllowAutoRedirect = $true
                $request.UserAgent = 'ai-quick-start-setup/1.0'

                $response = $request.GetResponse()
                $totalLength = [long]$response.ContentLength
                $bodyStream = $response.GetResponseStream()
                $fileStream = [System.IO.File]::Open(
                    $Destination,
                    [System.IO.FileMode]::Create,
                    [System.IO.FileAccess]::Write,
                    [System.IO.FileShare]::None
                )

                $buffer = [Array]::CreateInstance([byte], 65536)
                $totalRead = [long]0
                $lastReport = [long]0

                while ($true) {
                    $count = $bodyStream.Read($buffer, 0, $buffer.Length)
                    if ($count -le 0) {
                        break
                    }
                    $fileStream.Write($buffer, 0, $count)
                    $totalRead += $count

                    if (($totalRead - $lastReport) -ge 524288 -or ($totalLength -gt 0 -and $totalRead -ge $totalLength)) {
                        $lastReport = $totalRead
                        $megabytes = [string]::Format(
                            [System.Globalization.CultureInfo]::InvariantCulture,
                            '{0:F1}',
                            ($totalRead / 1MB)
                        )
                        if ($totalLength -gt 0) {
                            $percent = [int][Math]::Floor(($totalRead * 100.0) / $totalLength)
                            if ($percent -gt 100) {
                                $percent = 100
                            }
                            Set-Step 1 'running' ("Downloading Tailscale MSI: $megabytes MB ($percent%)")
                        } else {
                            Set-Step 1 'running' ("Downloading Tailscale MSI: $megabytes MB")
                        }
                    }
                }

                if ($totalRead -le 0) {
                    throw 'Downloaded file is empty.'
                }
                if ($totalLength -gt 0 -and $totalRead -ne $totalLength) {
                    throw 'Downloaded MSI size did not match Content-Length.'
                }
                return
            } catch {
                $safeError = Short-Text -Text $_.Exception.Message -MaxLength 240
                if ($attempt -ge 3) {
                    throw ('Tailscale MSI download failed after 3 attempts: ' + $safeError)
                }
                Set-Step 1 'running' ("Download attempt $attempt failed; retrying...")
                Start-Sleep -Seconds (2 * $attempt)
            } finally {
                if ($null -ne $fileStream) {
                    try {
                        $fileStream.Dispose()
                    } catch {
                    }
                    $fileStream = $null
                }
                if ($null -ne $bodyStream) {
                    try {
                        $bodyStream.Dispose()
                    } catch {
                    }
                    $bodyStream = $null
                }
                if ($null -ne $response) {
                    try {
                        $response.Close()
                    } catch {
                    }
                    $response = $null
                }
            }
        }
    }

    function Install-OrFindTailscale {
        $existing = Find-TailscaleExe
        if (-not [string]::IsNullOrWhiteSpace($existing)) {
            Set-Step 1 'running' 'Checking existing Tailscale installation...'
            $versionResult = Get-TailscaleVersion -ExePath $existing
            if (-not $versionResult.Ok) {
                throw ('Tailscale is present but version check failed: ' + $versionResult.Error)
            }
            return @{
                Exe = $existing
                Version = $versionResult.Version
                Skipped = $true
                RebootRequired = $false
            }
        }

        $architecture = Get-TailscaleArchitecture
        $url = 'https://pkgs.tailscale.com/stable/tailscale-setup-latest-' + $architecture + '.msi'
        $tempPath = [System.IO.Path]::Combine(
            [System.IO.Path]::GetTempPath(),
            ('aiqs-tailscale-' + [Guid]::NewGuid().ToString('N') + '.msi')
        )
        $rebootRequired = $false

        try {
            Download-TailscaleMsi -Url $url -Destination $tempPath
            Set-Step 1 'running' 'Installing Tailscale silently...'
            $installArguments = '/i "' + $tempPath + '" /qn /norestart TS_NOLAUNCH=1 TS_UNATTENDEDMODE=always'
            $installResult = Invoke-ProcessCapture -FilePath 'msiexec.exe' -Arguments $installArguments -TimeoutMs 600000
            if ($installResult.TimedOut) {
                throw 'Tailscale installer timed out.'
            }
            if ($installResult.ExitCode -notin @(0, 1641, 3010)) {
                $installError = Short-Text -Text (($installResult.StdErr + ' ' + $installResult.StdOut).Trim()) -MaxLength 240
                if ([string]::IsNullOrWhiteSpace($installError)) {
                    $installError = 'exit code ' + $installResult.ExitCode
                }
                throw ('Tailscale installer failed: ' + $installError)
            }

            $rebootRequired = ($installResult.ExitCode -eq 1641 -or $installResult.ExitCode -eq 3010)
            if ($rebootRequired) {
                Set-Step 1 'running' 'Tailscale installed (reboot requested); waiting for binary...'
            } else {
                Set-Step 1 'running' 'Waiting for Tailscale to become ready...'
            }

            $deadline = (Get-Date).AddSeconds(60)
            $lastVersionError = ''
            while ((Get-Date) -lt $deadline) {
                $installed = Find-TailscaleExe
                if (-not [string]::IsNullOrWhiteSpace($installed)) {
                    $versionResult = Get-TailscaleVersion -ExePath $installed
                    if ($versionResult.Ok) {
                        $tailscaleService = Get-Service -Name Tailscale -ErrorAction SilentlyContinue
                        if ($null -ne $tailscaleService -and $tailscaleService.Status -ne 'Running') {
                            try {
                                [void](Start-Service -Name Tailscale -ErrorAction Stop)
                            } catch {
                            }
                            $tailscaleService = Get-Service -Name Tailscale -ErrorAction SilentlyContinue
                        }
                        if ($null -eq $tailscaleService -or $tailscaleService.Status -eq 'Running' -or $rebootRequired) {
                            return @{
                                Exe = $installed
                                Version = $versionResult.Version
                                Skipped = $false
                                RebootRequired = $rebootRequired
                            }
                        }
                    }
                    $lastVersionError = $versionResult.Error
                }
                Start-Sleep -Seconds 2
            }

            if ($rebootRequired) {
                throw ('Tailscale installation requested a reboot and was not fully ready within 60 seconds. ' + $lastVersionError)
            }
            throw ('Tailscale was installed but did not become ready within 60 seconds. ' + $lastVersionError)
        } finally {
            if (Test-Path -LiteralPath $tempPath) {
                try {
                    Remove-Item -LiteralPath $tempPath -Force -ErrorAction SilentlyContinue
                } catch {
                }
            }
        }
    }

    function Get-TailscaleStatus {
        param([string]$ExePath)

        $result = Invoke-ProcessCapture -FilePath $ExePath -Arguments 'status --json' -TimeoutMs 15000
        $safeError = Short-Text -Text ([string]$result.StdErr.Trim()) -MaxLength 300
        if ([string]::IsNullOrWhiteSpace([string]$result.StdOut)) {
            if ([string]::IsNullOrWhiteSpace($safeError)) {
                $safeError = 'status command returned no data'
            }
            return @{ Ok = $false; Status = $null; Error = $safeError }
        }
        try {
            $statusObject = $result.StdOut | ConvertFrom-Json -ErrorAction Stop
            return @{ Ok = $true; Status = $statusObject; Error = $safeError }
        } catch {
            $parseError = Short-Text -Text $_.Exception.Message -MaxLength 200
            return @{ Ok = $false; Status = $null; Error = ('invalid status JSON: ' + $parseError) }
        }
    }

    function Get-TailscaleIPv4FromStatus {
        param([object]$StatusObject)

        if ($null -eq $StatusObject -or $null -eq $StatusObject.Self) {
            return ''
        }
        $addresses = @()
        try {
            if ($null -ne $StatusObject.Self.TailscaleIPs) {
                $addresses = @($StatusObject.Self.TailscaleIPs)
            }
        } catch {
            $addresses = @()
        }
        foreach ($address in $addresses) {
            $value = [string]$address
            if (Test-TailscaleIPv4 -Address $value) {
                return $value
            }
        }
        return ''
    }

    function Get-TailscaleHostFromStatus {
        param([object]$StatusObject)

        if ($null -eq $StatusObject -or $null -eq $StatusObject.Self) {
            return ''
        }
        try {
            if (-not [string]::IsNullOrWhiteSpace([string]$StatusObject.Self.HostName)) {
                return [string]$StatusObject.Self.HostName
            }
        } catch {
        }
        try {
            $dnsName = [string]$StatusObject.Self.DNSName
            if (-not [string]::IsNullOrWhiteSpace($dnsName)) {
                return $dnsName.TrimEnd('.')
            }
        } catch {
        }
        return ''
    }

    function Get-SanitizedHostname {
        $raw = [string]$env:COMPUTERNAME
        if ([string]::IsNullOrWhiteSpace($raw)) {
            try {
                $raw = [Net.Dns]::GetHostName()
            } catch {
                $raw = ''
            }
        }
        $value = $raw.ToLowerInvariant()
        $value = $value -replace '[^a-z0-9-]', '-'
        $value = $value -replace '-{2,}', '-'
        $value = $value.Trim('-')
        if ($value.Length -gt 63) {
            $value = $value.Substring(0, 63).TrimEnd('-')
        }
        if ([string]::IsNullOrWhiteSpace($value)) {
            $value = 'aiqs-pc'
        }
        return $value
    }

    function Enable-UnattendedBestEffort {
        param([string]$ExePath)

        $result = Invoke-ProcessCapture -FilePath $ExePath -Arguments 'set --unattended=true' -TimeoutMs 15000
        return ($result.ExitCode -eq 0 -and -not $result.TimedOut)
    }

    function Join-Tailnet {
        param([string]$ExePath)

        $service = Get-Service -Name Tailscale -ErrorAction SilentlyContinue
        if ($null -ne $service -and $service.Status -ne 'Running') {
            try {
                [void](Start-Service -Name Tailscale -ErrorAction Stop)
            } catch {
            }
            $serviceReadyDeadline = (Get-Date).AddSeconds(10)
            while ((Get-Date) -lt $serviceReadyDeadline) {
                $service = Get-Service -Name Tailscale -ErrorAction SilentlyContinue
                if ($null -eq $service -or $service.Status -eq 'Running') {
                    break
                }
                Start-Sleep -Seconds 1
            }
        }

        Set-Step 2 'running' 'Checking current tailnet connection...'
        $initialStatus = Get-TailscaleStatus -ExePath $ExePath
        if ($initialStatus.Ok) {
            $initialState = ''
            try {
                $initialState = [string]$initialStatus.Status.BackendState
            } catch {
                $initialState = ''
            }
            $initialIp = Get-TailscaleIPv4FromStatus -StatusObject $initialStatus.Status
            if ($initialState -eq 'Running' -and -not [string]::IsNullOrWhiteSpace($initialIp)) {
                $existingHost = Get-TailscaleHostFromStatus -StatusObject $initialStatus.Status
                $detail = 'Already connected: ' + $initialIp
                if (-not [string]::IsNullOrWhiteSpace($existingHost)) {
                    $detail += ' (' + $existingHost + ')'
                }
                if (Enable-UnattendedBestEffort -ExePath $ExePath) {
                    $detail += '; unattended enabled'
                }
                return @{
                    Skipped = $true
                    Ip = $initialIp
                    Host = $existingHost
                    Detail = $detail
                }
            }
        }

        if ([string]::IsNullOrWhiteSpace($TsAuthKey)) {
            throw 'AIQS_TS_AUTHKEY is required to join the tailnet.'
        }
        if ($TsAuthKey -match '[\s\x00-\x1F"]') {
            throw 'AIQS_TS_AUTHKEY contains unsupported whitespace, quotes, or control characters.'
        }

        $hostName = Get-SanitizedHostname
        Set-Step 2 'running' ("Joining tailnet as $hostName...")

        $helpResult = Invoke-ProcessCapture -FilePath $ExePath -Arguments 'up --help' -TimeoutMs 10000
        $helpText = [string]$helpResult.StdOut + ' ' + [string]$helpResult.StdErr
        $supportsTimeout = ($helpText.IndexOf('--timeout', [System.StringComparison]::Ordinal) -ge 0)
        $upArguments = 'up --auth-key=' + $TsAuthKey + ' --hostname=' + $hostName
        if ($supportsTimeout) {
            $upArguments += ' --timeout=60s'
        }

        $deadline = (Get-Date).AddSeconds(90)
        if ($supportsTimeout) {
            $upTimeout = 75000
        } else {
            $upTimeout = 80000
        }

        $upResult = Invoke-ProcessCapture -FilePath $ExePath -Arguments $upArguments -TimeoutMs $upTimeout
        $lastState = 'unknown'
        $lastError = Short-Text -Text (($upResult.StdErr + ' ' + $upResult.StdOut).Trim()) -MaxLength 260

        $statusAfterUp = Get-TailscaleStatus -ExePath $ExePath
        if ($statusAfterUp.Ok) {
            try {
                $lastState = [string]$statusAfterUp.Status.BackendState
            } catch {
                $lastState = 'unknown'
            }
            $ipAfterUp = Get-TailscaleIPv4FromStatus -StatusObject $statusAfterUp.Status
            if ($lastState -eq 'Running' -and -not [string]::IsNullOrWhiteSpace($ipAfterUp)) {
                $statusHost = Get-TailscaleHostFromStatus -StatusObject $statusAfterUp.Status
                $detail = 'Joined tailnet: ' + $ipAfterUp
                if (-not [string]::IsNullOrWhiteSpace($statusHost)) {
                    $detail += ' (' + $statusHost + ')'
                }
                if (Enable-UnattendedBestEffort -ExePath $ExePath) {
                    $detail += '; unattended enabled'
                }
                return @{
                    Skipped = $false
                    Ip = $ipAfterUp
                    Host = $statusHost
                    Detail = $detail
                }
            }
        } elseif (-not [string]::IsNullOrWhiteSpace($statusAfterUp.Error)) {
            $lastError = $statusAfterUp.Error
        }

        if (-not $upResult.TimedOut -and $upResult.ExitCode -ne 0) {
            $detail = 'tailnet join failed (exit ' + $upResult.ExitCode + ')'
            if (-not [string]::IsNullOrWhiteSpace($lastState)) {
                $detail += '; state=' + $lastState
            }
            if (-not [string]::IsNullOrWhiteSpace($lastError)) {
                $detail += '; ' + $lastError
            }
            throw (Short-Text -Text $detail -MaxLength 480)
        }

        while ((Get-Date) -lt $deadline) {
            $statusResult = Get-TailscaleStatus -ExePath $ExePath
            if ($statusResult.Ok) {
                try {
                    $lastState = [string]$statusResult.Status.BackendState
                } catch {
                    $lastState = 'unknown'
                }
                $ip = Get-TailscaleIPv4FromStatus -StatusObject $statusResult.Status
                if ($lastState -eq 'Running' -and -not [string]::IsNullOrWhiteSpace($ip)) {
                    $statusHost = Get-TailscaleHostFromStatus -StatusObject $statusResult.Status
                    $detail = 'Joined tailnet: ' + $ip
                    if (-not [string]::IsNullOrWhiteSpace($statusHost)) {
                        $detail += ' (' + $statusHost + ')'
                    }
                    if (Enable-UnattendedBestEffort -ExePath $ExePath) {
                        $detail += '; unattended enabled'
                    }
                    return @{
                        Skipped = $false
                        Ip = $ip
                        Host = $statusHost
                        Detail = $detail
                    }
                }
            } elseif (-not [string]::IsNullOrWhiteSpace($statusResult.Error)) {
                $lastError = $statusResult.Error
            }
            Start-Sleep -Seconds 2
        }

        $timeoutDetail = 'Timed out waiting for Tailscale to join (last state: ' + $lastState + ')'
        if (-not [string]::IsNullOrWhiteSpace($lastError)) {
            $timeoutDetail += '; ' + $lastError
        }
        throw (Short-Text -Text $timeoutDetail -MaxLength 480)
    }

    function Get-ServiceStartMode {
        param([string]$ServiceName)

        try {
            $cimService = Get-CimInstance -ClassName Win32_Service -Filter ("Name='" + $ServiceName + "'") -ErrorAction Stop
            if ($null -ne $cimService) {
                return [string]$cimService.StartMode
            }
        } catch {
        }
        try {
            $wmiService = Get-WmiObject -Class Win32_Service -Filter ("Name='" + $ServiceName + "'") -ErrorAction Stop
            if ($null -ne $wmiService) {
                return [string]$wmiService.StartMode
            }
        } catch {
        }
        return ''
    }

    function Find-OpenSshFirewallRule {
        try {
            $exact = Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($null -ne $exact) {
                return $exact
            }
        } catch {
        }
        try {
            $displayExact = Get-NetFirewallRule -DisplayName 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($null -ne $displayExact) {
                return $displayExact
            }
        } catch {
        }
        try {
            $variant = Get-NetFirewallRule -ErrorAction SilentlyContinue | Where-Object {
                $_.Direction -eq 'Inbound' -and (
                    $_.Name -like 'OpenSSH-Server-In-TCP*' -or
                    $_.DisplayName -like 'OpenSSH-Server-In-TCP*' -or
                    ($_.DisplayName -like '*OpenSSH*' -and $_.DisplayName -like '*TCP*')
                )
            } | Select-Object -First 1
            return $variant
        } catch {
            return $null
        }
    }

    function Test-Tcp22Listening {
        try {
            $connections = Get-NetTCPConnection -State Listen -LocalPort 22 -ErrorAction Stop
            if ($null -ne $connections -and @($connections).Count -gt 0) {
                return $true
            }
        } catch {
        }
        try {
            $listeners = [Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners()
            foreach ($endpoint in $listeners) {
                if ($endpoint.Port -eq 22) {
                    return $true
                }
            }
        } catch {
        }
        return $false
    }

    function Ensure-OpenSshFirewall {
        $rule = Find-OpenSshFirewallRule
        if ($null -eq $rule) {
            try {
                $rule = New-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -DisplayName 'OpenSSH Server (sshd)' -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -Profile Any -ErrorAction Stop
            } catch {
                throw ('Failed to create OpenSSH firewall rule: ' + (Protect-SecretText -Text $_.Exception.Message))
            }
        } else {
            try {
                [void](Enable-NetFirewallRule -Name $rule.Name -ErrorAction Stop)
                [void](Set-NetFirewallRule -Name $rule.Name -Enabled True -Direction Inbound -Action Allow -ErrorAction Stop)

                $portFilter = $null
                try {
                    $portFilter = Get-NetFirewallPortFilter -AssociatedNetFirewallRule $rule -ErrorAction Stop | Select-Object -First 1
                } catch {
                    $portFilter = $null
                }

                $protocol = ''
                $hasPort22 = $false
                if ($null -ne $portFilter) {
                    $protocol = [string]$portFilter.Protocol
                    foreach ($port in @($portFilter.LocalPort)) {
                        if ([string]$port -eq '22') {
                            $hasPort22 = $true
                            break
                        }
                    }
                }

                if ($protocol -ne 'TCP' -or -not $hasPort22) {
                    if ($null -ne $portFilter) {
                        try {
                            [void]($portFilter | Set-NetFirewallPortFilter -Protocol TCP -LocalPort 22 -ErrorAction Stop)
                        } catch {
                            [void](Set-NetFirewallRule -Name $rule.Name -Protocol TCP -LocalPort 22 -ErrorAction Stop)
                        }
                    } else {
                        [void](Set-NetFirewallRule -Name $rule.Name -Protocol TCP -LocalPort 22 -ErrorAction Stop)
                    }
                }
            } catch {
                throw ('Failed to update OpenSSH firewall rule: ' + (Protect-SecretText -Text $_.Exception.Message))
            }
        }

        $verified = Find-OpenSshFirewallRule
        if ($null -eq $verified) {
            throw 'OpenSSH firewall rule was not found after configuration.'
        }
        if ([string]$verified.Enabled -ne 'True' -or [string]$verified.Direction -ne 'Inbound' -or [string]$verified.Action -ne 'Allow') {
            throw 'OpenSSH firewall rule is not enabled, inbound, and allow.'
        }

        $verifyFilter = $null
        try {
            $verifyFilter = Get-NetFirewallPortFilter -AssociatedNetFirewallRule $verified -ErrorAction Stop | Select-Object -First 1
        } catch {
            $verifyFilter = $null
        }
        if ($null -eq $verifyFilter) {
            throw 'OpenSSH firewall port filter is missing.'
        }
        $verifyHasPort22 = $false
        foreach ($port in @($verifyFilter.LocalPort)) {
            if ([string]$port -eq '22') {
                $verifyHasPort22 = $true
                break
            }
        }
        if ([string]$verifyFilter.Protocol -ne 'TCP' -or -not $verifyHasPort22) {
            throw 'OpenSSH firewall rule does not allow inbound TCP 22.'
        }
    }

    function Ensure-OpenSshServer {
        $rebootNeeded = $false
        $service = Get-Service -Name sshd -ErrorAction SilentlyContinue

        if ($null -eq $service) {
            Set-Step 3 'running' 'Installing OpenSSH Server capability (may take several minutes)...'
            try {
                $capabilityResult = Add-WindowsCapability -Online -Name 'OpenSSH.Server~~~~0.0.1.0' -ErrorAction Stop
                foreach ($capability in @($capabilityResult)) {
                    if ($null -ne $capability -and $capability.RestartNeeded) {
                        $rebootNeeded = $true
                    }
                }
            } catch {
                $capabilityError = Protect-SecretText -Text $_.Exception.Message
                Set-Step 3 'running' 'Add-WindowsCapability failed; trying DISM fallback...'
                $dismResult = Invoke-ProcessCapture -FilePath 'dism.exe' -Arguments '/Online /Add-Capability /CapabilityName:OpenSSH.Server~~~~0.0.1.0 /NoRestart' -TimeoutMs 600000
                if ($dismResult.TimedOut) {
                    throw ('OpenSSH DISM fallback timed out. Add-WindowsCapability error: ' + $capabilityError)
                }
                if ($dismResult.ExitCode -notin @(0, 1641, 3010)) {
                    $dismText = Short-Text -Text (($dismResult.StdOut + ' ' + $dismResult.StdErr).Trim()) -MaxLength 320
                    throw ('OpenSSH installation failed. Add-WindowsCapability: ' + $capabilityError + '; DISM exit ' + $dismResult.ExitCode + ': ' + $dismText)
                }
                if ($dismResult.ExitCode -eq 1641 -or $dismResult.ExitCode -eq 3010) {
                    $rebootNeeded = $true
                }
            }

            $serviceDeadline = (Get-Date).AddSeconds(15)
            do {
                $service = Get-Service -Name sshd -ErrorAction SilentlyContinue
                if ($null -ne $service) {
                    break
                }
                if ((Get-Date) -ge $serviceDeadline) {
                    break
                }
                Start-Sleep -Seconds 1
            } while ($true)

            if ($null -eq $service) {
                if ($rebootNeeded) {
                    throw 'OpenSSH Server was installed but a reboot is required before the sshd service is available.'
                }
                throw 'OpenSSH Server capability installation completed but the sshd service was not found.'
            }
        }

        Set-Step 3 'running' 'Configuring sshd service...'
        try {
            [void](Set-Service -Name sshd -StartupType Automatic -ErrorAction Stop)
        } catch {
            $scResult = Invoke-ProcessCapture -FilePath 'sc.exe' -Arguments 'config sshd start= auto' -TimeoutMs 15000
            if ($scResult.ExitCode -ne 0) {
                throw ('Failed to set sshd startup type: ' + (Protect-SecretText -Text $_.Exception.Message))
            }
        }

        $service = Get-Service -Name sshd -ErrorAction Stop
        if ($service.Status -ne 'Running') {
            Set-Step 3 'running' 'Starting sshd...'
            try {
                [void](Start-Service -Name sshd -ErrorAction Stop)
            } catch {
                throw ('Failed to start sshd: ' + (Protect-SecretText -Text $_.Exception.Message))
            }

            $startDeadline = (Get-Date).AddSeconds(30)
            while ((Get-Date) -lt $startDeadline) {
                $service = Get-Service -Name sshd -ErrorAction SilentlyContinue
                if ($null -ne $service -and $service.Status -eq 'Running') {
                    break
                }
                Start-Sleep -Seconds 1
            }
        }

        $service = Get-Service -Name sshd -ErrorAction SilentlyContinue
        if ($null -eq $service -or $service.Status -ne 'Running') {
            throw 'sshd did not reach the Running state.'
        }

        $startMode = Get-ServiceStartMode -ServiceName 'sshd'
        if ($startMode -notin @('Auto', 'Automatic')) {
            throw ("sshd startup mode is '" + $startMode + "', expected Automatic.")
        }

        Set-Step 3 'running' 'Configuring OpenSSH firewall rule...'
        Ensure-OpenSshFirewall

        Set-Step 3 'running' 'Verifying TCP 22 listener...'
        $listenDeadline = (Get-Date).AddSeconds(30)
        $listening = $false
        while ((Get-Date) -lt $listenDeadline) {
            if (Test-Tcp22Listening) {
                $listening = $true
                break
            }
            Start-Sleep -Seconds 1
        }
        if (-not $listening) {
            throw 'sshd is running but TCP 22 is not listening.'
        }

        $detail = 'sshd Running/Automatic; TCP 22 listening; firewall enabled'
        if ($rebootNeeded) {
            $detail += ' (reboot was requested)'
        }
        return $detail
    }

    function Read-Utf8File {
        param([string]$Path)

        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
            return @{ Exists = $false; Text = '' }
        }
        $bytes = [System.IO.File]::ReadAllBytes($Path)
        $offset = 0
        if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
            $offset = 3
        }
        $text = ''
        if ($bytes.Length -gt $offset) {
            $encoding = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false, $false)
            $text = $encoding.GetString($bytes, $offset, $bytes.Length - $offset)
        }
        return @{ Exists = $true; Text = $text }
    }

    function Test-MuseKeyInText {
        param([AllowNull()][string]$Text)

        if ($null -eq $Text) {
            return $false
        }
        $lines = [regex]::Split($Text, "\r\n|\n|\r")
        foreach ($line in $lines) {
            $trimmed = $line.Trim()
            if ($trimmed.Length -eq 0 -or $trimmed.StartsWith('#')) {
                continue
            }
            $parts = $trimmed -split '\s+'
            for ($index = 0; $index -lt ($parts.Length - 1); $index++) {
                $token = [string]$parts[$index]
                if ($token -ceq $museType -or
                    $token.StartsWith('ssh-', [System.StringComparison]::Ordinal) -or
                    $token.StartsWith('ecdsa-sha2-', [System.StringComparison]::Ordinal) -or
                    $token.StartsWith('sk-', [System.StringComparison]::Ordinal)) {
                    return (($token -ceq $museType) -and ([string]$parts[$index + 1] -ceq $museBody))
                }
            }
        }
        return $false
    }

    function Get-AclSid {
        param([object]$Rule)

        try {
            return $Rule.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value
        } catch {
            return ''
        }
    }

    function Ensure-MuseKey {
        $existingFile = Read-Utf8File -Path $keyPath
        $alreadyPresent = ($existingFile.Exists -and (Test-MuseKeyInText -Text $existingFile.Text))

        if (-not $alreadyPresent) {
            try {
                $directory = [System.IO.Path]::GetDirectoryName($keyPath)
                if (-not [System.IO.Directory]::Exists($directory)) {
                    [void][System.IO.Directory]::CreateDirectory($directory)
                }

                $existingText = [string]$existingFile.Text
                $newLine = [Environment]::NewLine
                if ($existingText.IndexOf("`r`n", [System.StringComparison]::Ordinal) -ge 0) {
                    $newLine = "`r`n"
                } elseif ($existingText.IndexOf("`n", [System.StringComparison]::Ordinal) -ge 0) {
                    $newLine = "`n"
                }

                $prefix = $existingText
                if ($prefix.Length -gt 0 -and -not $prefix.EndsWith("`n") -and -not $prefix.EndsWith("`r")) {
                    $prefix += $newLine
                }
                $newText = $prefix + $museLine + $newLine
                $encoding = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
                $bytes = $encoding.GetBytes($newText)
                [System.IO.File]::WriteAllBytes($keyPath, $bytes)
            } catch {
                throw ('Failed to write administrators_authorized_keys: ' + (Protect-SecretText -Text $_.Exception.Message))
            }
        }

        $icaclsPath = 'icacls.exe'
        try {
            if (-not [string]::IsNullOrWhiteSpace([string]$env:SystemRoot)) {
                $candidate = Join-Path ([string]$env:SystemRoot) 'System32\icacls.exe'
                if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                    $icaclsPath = $candidate
                }
            }
        } catch {
        }

        try {
            $aclArguments = '"' + $keyPath + '" /inheritance:r /grant:r *S-1-5-18:(F) *S-1-5-32-544:(F)'
            $aclResult = Invoke-ProcessCapture -FilePath $icaclsPath -Arguments $aclArguments -TimeoutMs 30000
            if ($aclResult.TimedOut) {
                throw 'icacls timed out.'
            }
            if ($aclResult.ExitCode -ne 0) {
                $icaclsText = Short-Text -Text (($aclResult.StdOut + ' ' + $aclResult.StdErr).Trim()) -MaxLength 320
                throw ('icacls failed with exit code ' + $aclResult.ExitCode + ': ' + $icaclsText)
            }
        } catch {
            throw ('Failed to fix administrators_authorized_keys ACL: ' + (Protect-SecretText -Text $_.Exception.Message))
        }

        try {
            $security = Get-Acl -LiteralPath $keyPath
            if (-not $security.AreAccessRulesProtected) {
                throw 'ACL inheritance is still enabled.'
            }

            $requiredSids = @('S-1-5-18', 'S-1-5-32-544')
            foreach ($accessRule in @($security.Access)) {
                if ($accessRule.AccessControlType -ne [Security.AccessControl.AccessControlType]::Allow) {
                    continue
                }
                $sid = Get-AclSid -Rule $accessRule
                if (-not [string]::IsNullOrWhiteSpace($sid) -and ($requiredSids -notcontains $sid)) {
                    $removeArguments = '"' + $keyPath + '" /remove:g *' + $sid
                    $removeResult = Invoke-ProcessCapture -FilePath $icaclsPath -Arguments $removeArguments -TimeoutMs 30000
                    if ($removeResult.ExitCode -ne 0) {
                        throw ('icacls could not remove extra access for ' + $sid + '.')
                    }
                }
            }

            $security = Get-Acl -LiteralPath $keyPath
            $hasSystem = $false
            $hasAdmins = $false
            foreach ($accessRule in @($security.Access)) {
                if ($accessRule.AccessControlType -ne [Security.AccessControl.AccessControlType]::Allow) {
                    continue
                }
                $sid = Get-AclSid -Rule $accessRule
                if ($requiredSids -notcontains $sid) {
                    throw 'ACL still grants access to an unexpected principal.'
                }
                $rights = [string]$accessRule.FileSystemRights
                if ($sid -eq 'S-1-5-18' -and $rights.IndexOf('FullControl', [System.StringComparison]::Ordinal) -ge 0) {
                    $hasSystem = $true
                }
                if ($sid -eq 'S-1-5-32-544' -and $rights.IndexOf('FullControl', [System.StringComparison]::Ordinal) -ge 0) {
                    $hasAdmins = $true
                }
            }
            if (-not $hasSystem -or -not $hasAdmins) {
                throw 'ACL does not grant FullControl to SYSTEM and Administrators.'
            }
        } catch {
            throw ('Failed to verify administrators_authorized_keys ACL: ' + (Protect-SecretText -Text $_.Exception.Message))
        }

        $verifyFile = Read-Utf8File -Path $keyPath
        if (-not $verifyFile.Exists -or -not (Test-MuseKeyInText -Text $verifyFile.Text)) {
            throw 'Muse public key is not present after writing.'
        }

        if ($alreadyPresent) {
            return 'Already present: Muse public key; ACL restricted (admin accounts)'
        }
        return 'Muse public key added; ACL restricted (admin accounts)'
    }

    function Get-SummaryData {
        $hostName = [string]$env:COMPUTERNAME
        if ([string]::IsNullOrWhiteSpace($hostName)) {
            try {
                $hostName = [Net.Dns]::GetHostName()
            } catch {
                $hostName = 'unknown'
            }
        }

        $userName = [string]$env:USERNAME
        if ([string]::IsNullOrWhiteSpace($userName)) {
            $userName = 'user'
        }
        $userDomain = [string]$env:USERDOMAIN
        $userDisplay = $userName
        if (-not [string]::IsNullOrWhiteSpace($userDomain) -and $userDomain -ne $hostName) {
            $userDisplay = $userDomain + '\' + $userName
        }

        $ip = $tailscaleIp
        if ([string]::IsNullOrWhiteSpace($ip) -and -not [string]::IsNullOrWhiteSpace($tailscaleExe)) {
            try {
                $statusResult = Get-TailscaleStatus -ExePath $tailscaleExe
                if ($statusResult.Ok) {
                    $backendState = [string]$statusResult.Status.BackendState
                    if ($backendState -eq 'Running') {
                        $ip = Get-TailscaleIPv4FromStatus -StatusObject $statusResult.Status
                    }
                }
            } catch {
            }
        }

        $sshdStatus = 'not installed'
        $sshdStartup = 'unknown'
        try {
            $service = Get-Service -Name sshd -ErrorAction SilentlyContinue
            if ($null -ne $service) {
                $sshdStatus = [string]$service.Status
                $startMode = Get-ServiceStartMode -ServiceName 'sshd'
                if (-not [string]::IsNullOrWhiteSpace($startMode)) {
                    if ($startMode -eq 'Auto') {
                        $sshdStartup = 'Automatic'
                    } else {
                        $sshdStartup = $startMode
                    }
                }
            }
        } catch {
        }

        $keyPresent = $false
        try {
            $keyFile = Read-Utf8File -Path $keyPath
            if ($keyFile.Exists -and (Test-MuseKeyInText -Text $keyFile.Text)) {
                $keyPresent = $true
            }
        } catch {
        }

        $ipDisplay = 'unavailable'
        $sshDisplay = 'unavailable (Tailscale is not connected)'
        if (-not [string]::IsNullOrWhiteSpace($ip)) {
            $ipDisplay = $ip
            $sshDisplay = 'ssh ' + $userName + '@' + $ip
        }
        $keyDisplay = 'missing (administrators_authorized_keys)'
        if ($keyPresent) {
            $keyDisplay = 'present (administrators_authorized_keys)'
        }

        $blockLines = @(
            'AI Quick Start - Connection Summary',
            ('Hostname: ' + $hostName),
            ('User: ' + $userDisplay),
            ('Tailscale IPv4: ' + $ipDisplay),
            ('sshd: ' + $sshdStatus + ' / ' + $sshdStartup),
            ('Muse key: ' + $keyDisplay),
            ('SSH: ' + $sshDisplay),
            'Note: administrators_authorized_keys applies only to administrator-group accounts.'
        )

        return @{
            hostname = $hostName
            username = $userName
            userDisplay = $userDisplay
            tailscaleIp = $ip
            sshdStatus = $sshdStatus
            sshdStartup = $sshdStartup
            keyPresent = $keyPresent
            keyPath = $keyPath
            block = ($blockLines -join [Environment]::NewLine)
        }
    }

    try {
        if ($DryRun) {
            $architecture = 'supported architecture'
            try {
                $architecture = Get-TailscaleArchitecture
            } catch {
            }

            Set-Step 0 'skipped' 'Dry run: would verify administrator rights'
            Set-Step 1 'skipped' ('Dry run: would use existing Tailscale or install the ' + $architecture + ' MSI')
            Set-Step 2 'skipped' 'Dry run: would skip if already connected, otherwise join tailnet'
            Set-Step 3 'skipped' 'Dry run: would install/start OpenSSH Server and allow inbound TCP 22'
            Set-Step 4 'skipped' 'Dry run: would ensure Muse public key in administrators_authorized_keys with restricted ACL'

            $hostName = [string]$env:COMPUTERNAME
            if ([string]::IsNullOrWhiteSpace($hostName)) {
                $hostName = 'unknown'
            }
            $userName = [string]$env:USERNAME
            if ([string]::IsNullOrWhiteSpace($userName)) {
                $userName = 'user'
            }
            $blockLines = @(
                'AI Quick Start - Connection Summary (dry run)',
                ('Hostname: ' + $hostName),
                ('User: ' + $userName),
                'Tailscale IPv4: unchanged',
                'sshd: unchanged',
                'Muse key: unchanged',
                'SSH: not generated in dry run',
                'Note: administrators_authorized_keys applies only to administrator-group accounts.'
            )
            Set-Summary -Values @{
                hostname = $hostName
                username = $userName
                userDisplay = $userName
                tailscaleIp = ''
                sshdStatus = 'unchanged'
                sshdStartup = 'unchanged'
                keyPresent = $false
                keyPath = $keyPath
                block = ($blockLines -join [Environment]::NewLine)
            }
            Set-Step 5 'done' 'Dry run complete; no changes made'
            Complete-Setup -Success $true
            return
        }

        if ($AlreadyCheckedAdmin) {
            $isAdmin = $true
            Set-Step 0 'done' 'Running as administrator'
        } else {
            $isAdmin = Test-Admin
            if ($isAdmin) {
                Set-Step 0 'done' 'Running as administrator'
            } else {
                Set-Step 0 'failed' 'Administrator rights are required to install Tailscale and OpenSSH Server'
            }
        }

        if (-not $isAdmin) {
            Set-Step 1 'skipped' 'Skipped: administrator rights are required'
            Set-Step 2 'skipped' 'Skipped: administrator rights are required'
            Set-Step 3 'skipped' 'Skipped: administrator rights are required'
            Set-Step 4 'skipped' 'Skipped: administrator rights are required'

            Set-Step 5 'running' 'Collecting connection summary...'
            $summary = Get-SummaryData
            Set-Summary -Values $summary
            Set-Step 5 'done' 'Connection summary ready; setup failed'
            Complete-Setup -Success $false -ErrorMessage 'Administrator rights are required.'
            return
        }

        Set-Step 1 'running' 'Checking for Tailscale...'
        try {
            $tailscaleResult = Install-OrFindTailscale
            $tailscaleExe = [string]$tailscaleResult.Exe
            $tailscaleStepOk = $true
            if ($tailscaleResult.Skipped) {
                Set-Step 1 'skipped' ('Already installed: ' + $tailscaleResult.Version)
            } elseif ($tailscaleResult.RebootRequired) {
                Set-Step 1 'done' ('Installed: ' + $tailscaleResult.Version + ' (reboot required)')
            } else {
                Set-Step 1 'done' ('Installed: ' + $tailscaleResult.Version)
            }
        } catch {
            $tailscaleStepOk = $false
            Set-Step 1 'failed' (Short-Text -Text $_.Exception.Message -MaxLength 480)
        }

        Set-Step 2 'running' 'Checking tailnet connection...'
        try {
            if ([string]::IsNullOrWhiteSpace($tailscaleExe)) {
                throw 'Cannot join tailnet: Tailscale is not installed.'
            }
            $joinResult = Join-Tailnet -ExePath $tailscaleExe
            $tailscaleIp = [string]$joinResult.Ip
            $tailscaleHost = [string]$joinResult.Host
            $joinStepOk = $true
            if ($joinResult.Skipped) {
                Set-Step 2 'skipped' (Short-Text -Text $joinResult.Detail -MaxLength 480)
            } else {
                Set-Step 2 'done' (Short-Text -Text $joinResult.Detail -MaxLength 480)
            }
        } catch {
            $joinStepOk = $false
            Set-Step 2 'failed' (Short-Text -Text $_.Exception.Message -MaxLength 480)
        }

        Set-Step 3 'running' 'Checking OpenSSH Server...'
        try {
            $sshDetail = Ensure-OpenSshServer
            $sshStepOk = $true
            Set-Step 3 'done' $sshDetail
        } catch {
            $sshStepOk = $false
            Set-Step 3 'failed' (Short-Text -Text $_.Exception.Message -MaxLength 480)
        }

        Set-Step 4 'running' 'Ensuring Muse public key...'
        try {
            $keyDetail = Ensure-MuseKey
            $keyStepOk = $true
            if ($keyDetail.StartsWith('Already present:', [System.StringComparison]::Ordinal)) {
                Set-Step 4 'skipped' $keyDetail
            } else {
                Set-Step 4 'done' $keyDetail
            }
        } catch {
            $keyStepOk = $false
            Set-Step 4 'failed' (Short-Text -Text $_.Exception.Message -MaxLength 480)
        }

        Set-Step 5 'running' 'Collecting connection summary...'
        $summary = Get-SummaryData
        Set-Summary -Values $summary

        $overallSuccess = ($isAdmin -and $tailscaleStepOk -and $joinStepOk -and $sshStepOk -and $keyStepOk)
        if ($overallSuccess) {
            Set-Step 5 'done' 'Connection summary ready'
        } else {
            Set-Step 5 'done' 'Connection summary ready; setup finished with failures'
        }
        Complete-Setup -Success $overallSuccess
    } catch {
        $unexpected = Short-Text -Text $_.Exception.Message -MaxLength 480
        $sync = $State['sync']
        [System.Threading.Monitor]::Enter($sync)
        try {
            for ($index = 0; $index -lt $State['steps'].Length; $index++) {
                $step = $State['steps'][$index]
                if ($step['state'] -eq 'pending' -or $step['state'] -eq 'running') {
                    $step['state'] = 'failed'
                    $step['detail'] = $unexpected
                    $State['version'] = [int]$State['version'] + 1
                }
            }
        } finally {
            [System.Threading.Monitor]::Exit($sync)
        }

        try {
            $summary = Get-SummaryData
            Set-Summary -Values $summary
            Set-Step 5 'done' 'Connection summary ready; setup failed unexpectedly'
        } catch {
        }
        Complete-Setup -Success $false -ErrorMessage $unexpected
    } finally {
        $ApiKey = $null
        $TsAuthKey = $null
    }
}

function Get-AiqsConsoleSize {
    $width = 0
    $height = 0
    try {
        $width = [int][Console]::WindowWidth
        $height = [int][Console]::WindowHeight
    } catch {
    }
    if ($width -le 0 -or $height -le 0) {
        try {
            $size = $Host.UI.RawUI.WindowSize
            $width = [int]$size.Width
            $height = [int]$size.Height
        } catch {
        }
    }
    return @{ Width = $width; Height = $height }
}

function Test-AiqsCanUseSplit {
    try {
        if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected -or [Console]::IsErrorRedirected) {
            return $false
        }
    } catch {
        return $false
    }
    $size = Get-AiqsConsoleSize
    return ($size.Width -ge 100 -and $size.Height -ge 24)
}

function Get-AiqsCodePointWidth {
    param([int]$CodePoint)

    if ($CodePoint -le 0) {
        return 0
    }
    if ($CodePoint -lt 32 -or $CodePoint -eq 127) {
        return 0
    }
    if (($CodePoint -ge 0x0300 -and $CodePoint -le 0x036F) -or
        ($CodePoint -ge 0x1AB0 -and $CodePoint -le 0x1AFF) -or
        ($CodePoint -ge 0x1DC0 -and $CodePoint -le 0x1DFF) -or
        ($CodePoint -ge 0x200B -and $CodePoint -le 0x200F) -or
        ($CodePoint -ge 0x202A -and $CodePoint -le 0x202E) -or
        ($CodePoint -ge 0x2060 -and $CodePoint -le 0x206F) -or
        ($CodePoint -ge 0x20D0 -and $CodePoint -le 0x20FF) -or
        ($CodePoint -ge 0xFE00 -and $CodePoint -le 0xFE0F) -or
        ($CodePoint -ge 0xFE20 -and $CodePoint -le 0xFE2F) -or
        ($CodePoint -ge 0xE0100 -and $CodePoint -le 0xE01EF)) {
        return 0
    }
    if (($CodePoint -ge 0x1100 -and $CodePoint -le 0x115F) -or
        $CodePoint -eq 0x2329 -or $CodePoint -eq 0x232A -or
        ($CodePoint -ge 0x2E80 -and $CodePoint -le 0xA4CF -and $CodePoint -ne 0x303F) -or
        ($CodePoint -ge 0xAC00 -and $CodePoint -le 0xD7A3) -or
        ($CodePoint -ge 0xF900 -and $CodePoint -le 0xFAFF) -or
        ($CodePoint -ge 0xFE10 -and $CodePoint -le 0xFE19) -or
        ($CodePoint -ge 0xFE30 -and $CodePoint -le 0xFE6F) -or
        ($CodePoint -ge 0xFF00 -and $CodePoint -le 0xFF60) -or
        ($CodePoint -ge 0xFFE0 -and $CodePoint -le 0xFFE6) -or
        ($CodePoint -ge 0x1F300 -and $CodePoint -le 0x1FAFF) -or
        ($CodePoint -ge 0x20000 -and $CodePoint -le 0x3FFFD)) {
        return 2
    }
    return 1
}

function Get-AiqsDisplayWidth {
    param([AllowNull()][string]$Text)

    if ($null -eq $Text) {
        return 0
    }
    $width = 0
    $index = 0
    while ($index -lt $Text.Length) {
        $codePoint = [int]$Text[$index]
        $length = 1
        if ([char]::IsHighSurrogate($Text[$index]) -and
            ($index + 1) -lt $Text.Length -and
            [char]::IsLowSurrogate($Text[$index + 1])) {
            $codePoint = [char]::ConvertToUtf32($Text, $index)
            $length = 2
        }
        $width += Get-AiqsCodePointWidth -CodePoint $codePoint
        $index += $length
    }
    return $width
}

function Get-AiqsTextPrefixByWidth {
    param(
        [AllowNull()][string]$Text,
        [int]$Width
    )

    if ($null -eq $Text -or $Width -le 0) {
        return ''
    }
    $builder = New-Object System.Text.StringBuilder
    $width = 0
    $index = 0
    while ($index -lt $Text.Length) {
        $codePoint = [int]$Text[$index]
        $length = 1
        if ([char]::IsHighSurrogate($Text[$index]) -and
            ($index + 1) -lt $Text.Length -and
            [char]::IsLowSurrogate($Text[$index + 1])) {
            $codePoint = [char]::ConvertToUtf32($Text, $index)
            $length = 2
        }
        $charWidth = Get-AiqsCodePointWidth -CodePoint $codePoint
        if ($width + $charWidth -gt $Width) {
            break
        }
        [void]$builder.Append($Text.Substring($index, $length))
        $width += $charWidth
        $index += $length
    }
    return $builder.ToString()
}

function Get-AiqsTextTailByWidth {
    param(
        [AllowNull()][string]$Text,
        [int]$Width
    )

    if ($null -eq $Text -or $Width -le 0) {
        return ''
    }
    if ((Get-AiqsDisplayWidth -Text $Text) -le $Width) {
        return $Text
    }

    $starts = New-Object System.Collections.ArrayList
    $index = 0
    while ($index -lt $Text.Length) {
        [void]$starts.Add($index)
        if ([char]::IsHighSurrogate($Text[$index]) -and
            ($index + 1) -lt $Text.Length -and
            [char]::IsLowSurrogate($Text[$index + 1])) {
            $index += 2
        } else {
            $index++
        }
    }

    $used = 0
    $keepFrom = $Text.Length
    for ($position = $starts.Count - 1; $position -ge 0; $position--) {
        $start = [int]$starts[$position]
        $codePoint = [int]$Text[$start]
        $length = 1
        if ([char]::IsHighSurrogate($Text[$start]) -and
            ($start + 1) -lt $Text.Length -and
            [char]::IsLowSurrogate($Text[$start + 1])) {
            $codePoint = [char]::ConvertToUtf32($Text, $start)
            $length = 2
        }
        $charWidth = Get-AiqsCodePointWidth -CodePoint $codePoint
        if ($used + $charWidth -gt $Width) {
            break
        }
        $used += $charWidth
        $keepFrom = $start
    }
    return $Text.Substring($keepFrom)
}

function Format-AiqsCell {
    param(
        [AllowNull()][string]$Text,
        [int]$Width
    )

    if ($Width -le 0) {
        return ''
    }
    $value = [string]$Text
    if ($null -eq $Text) {
        $value = ''
    }
    $value = [regex]::Replace($value, '\r\n|\n|\r|\t', ' ')
    $value = [regex]::Replace($value, '[\x00-\x1F\x7F]', '')
    $currentWidth = Get-AiqsDisplayWidth -Text $value
    if ($currentWidth -le $Width) {
        return $value + (' ' * ($Width - $currentWidth))
    }
    $prefix = Get-AiqsTextPrefixByWidth -Text $value -Width $Width
    $prefixWidth = Get-AiqsDisplayWidth -Text $prefix
    if ($prefixWidth -lt $Width) {
        $prefix += (' ' * ($Width - $prefixWidth))
    }
    return $prefix
}

function Wrap-AiqsText {
    param(
        [AllowNull()][string]$Text,
        [int]$Width,
        [int]$MaxLines = 0
    )

    if ($Width -lt 1) {
        $Width = 1
    }
    $value = [string]$Text
    if ($null -eq $Text) {
        $value = ''
    }
    $value = [regex]::Replace($value, '\x1B\[[0-9;?]*[ -/]*[@-~]', '')
    $value = [regex]::Replace($value, '[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]', '')
    $value = $value -replace "`t", '    '

    $paragraphs = [regex]::Split($value, "\r\n|\n|\r")
    $output = New-Object System.Collections.ArrayList
    $truncated = $false

    foreach ($paragraph in $paragraphs) {
        if ($truncated) {
            break
        }
        if ($paragraph.Length -eq 0) {
            if ($MaxLines -gt 0 -and $output.Count -ge $MaxLines) {
                $truncated = $true
                break
            }
            [void]$output.Add('')
            continue
        }

        $line = New-Object System.Text.StringBuilder
        $lineWidth = 0
        $index = 0
        while ($index -lt $paragraph.Length) {
            $codePoint = [int]$paragraph[$index]
            $length = 1
            if ([char]::IsHighSurrogate($paragraph[$index]) -and
                ($index + 1) -lt $paragraph.Length -and
                [char]::IsLowSurrogate($paragraph[$index + 1])) {
                $codePoint = [char]::ConvertToUtf32($paragraph, $index)
                $length = 2
            }
            $charWidth = Get-AiqsCodePointWidth -CodePoint $codePoint

            if ($charWidth -gt 0 -and $lineWidth + $charWidth -gt $Width -and $line.Length -gt 0) {
                if ($MaxLines -gt 0 -and $output.Count -ge $MaxLines) {
                    $truncated = $true
                    break
                }
                [void]$output.Add($line.ToString())
                [void]$line.Clear()
                $lineWidth = 0
            }

            [void]$line.Append($paragraph.Substring($index, $length))
            $lineWidth += $charWidth
            $index += $length
        }

        if ($truncated) {
            break
        }
        if ($line.Length -gt 0) {
            if ($MaxLines -gt 0 -and $output.Count -ge $MaxLines) {
                $truncated = $true
                break
            }
            [void]$output.Add($line.ToString())
        }
    }

    if ($truncated -and $MaxLines -gt 0 -and $output.Count -gt 0) {
        $lastLine = [string]$output[$output.Count - 1]
        if ($Width -ge 3) {
            $lastLine = (Get-AiqsTextPrefixByWidth -Text $lastLine -Width ($Width - 3)) + '...'
        } else {
            $lastLine = '...'
        }
        $output[$output.Count - 1] = $lastLine
    }

    if ($output.Count -eq 0) {
        [void]$output.Add('')
    }
    return $output.ToArray()
}

function Get-AiqsPanelLines {
    param(
        [hashtable]$Snapshot,
        [int]$Width,
        [int]$Height
    )

    if ($Width -lt 1) {
        $Width = 1
    }
    $detailWidth = [Math]::Max(1, $Width - 4)
    $blocks = @()
    $stepCount = $Snapshot.steps.Length

    for ($index = 0; $index -lt $stepCount; $index++) {
        $step = $Snapshot.steps[$index]
        $marker = Get-AiqsStateMarker -StepState ([string]$step.state)
        $title = $marker + ' ' + ($index + 1) + '. ' + [string]$step.name
        $details = @()
        if (-not [string]::IsNullOrWhiteSpace([string]$step.detail)) {
            $details = @(Wrap-AiqsText -Text ([string]$step.detail) -Width $detailWidth -MaxLines 4)
        }
        $blocks += @{ Title = $title; Details = $details }
    }

    $summaryLines = @()
    if ($Snapshot.complete) {
        $summary = $Snapshot.summary
        $summaryLines += 'SUMMARY'

        $userName = [string]$summary.username
        if ([string]::IsNullOrWhiteSpace($userName)) {
            $userName = 'user'
        }
        $ip = [string]$summary.tailscaleIp
        if (-not [string]::IsNullOrWhiteSpace($ip)) {
            $sshLine = 'ssh ' + $userName + '@' + $ip
        } else {
            $sshLine = 'SSH unavailable'
        }
        $summaryLines += @(Wrap-AiqsText -Text $sshLine -Width $Width -MaxLines 2)

        $hostValue = [string]$summary.hostname
        if ([string]::IsNullOrWhiteSpace($hostValue)) {
            $hostValue = 'unknown'
        }
        $summaryLines += @(Wrap-AiqsText -Text ('Host: ' + $hostValue) -Width $Width -MaxLines 2)

        $sshdStatus = [string]$summary.sshdStatus
        if ([string]::IsNullOrWhiteSpace($sshdStatus)) {
            $sshdStatus = 'unknown'
        }
        $sshdStartup = [string]$summary.sshdStartup
        if ([string]::IsNullOrWhiteSpace($sshdStartup)) {
            $sshdStartup = 'unknown'
        }
        $summaryLines += @(Wrap-AiqsText -Text ('sshd: ' + $sshdStatus + '/' + $sshdStartup) -Width $Width -MaxLines 2)

        if ([bool]$summary.keyPresent) {
            $keyText = 'Key: present (admin accounts)'
        } else {
            $keyText = 'Key: missing (admin accounts)'
        }
        $summaryLines += @(Wrap-AiqsText -Text $keyText -Width $Width -MaxLines 2)
    }

    $available = [Math]::Max(1, $Height)
    $essential = 1 + $blocks.Count + $summaryLines.Count
    $budget = [Math]::Max(0, $available - $essential)
    $allocations = @(0, 0, 0, 0, 0, 0)

    for ($index = 0; $index -lt $blocks.Count -and $budget -gt 0; $index++) {
        if ($blocks[$index].Details.Count -gt 0) {
            $allocations[$index] = 1
            $budget--
        }
    }

    $priority = @()
    foreach ($priorityState in @('failed', 'running')) {
        for ($index = 0; $index -lt $stepCount; $index++) {
            if ([string]$Snapshot.steps[$index].state -eq $priorityState) {
                $priority += $index
            }
        }
    }
    for ($index = 0; $index -lt $stepCount; $index++) {
        if ($priority -notcontains $index) {
            $priority += $index
        }
    }

    $madeProgress = $true
    while ($budget -gt 0 -and $madeProgress) {
        $madeProgress = $false
        foreach ($index in $priority) {
            if ($budget -le 0) {
                break
            }
            if ($allocations[$index] -lt $blocks[$index].Details.Count) {
                $allocations[$index]++
                $budget--
                $madeProgress = $true
            }
        }
    }

    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add('SETUP PROGRESS')
    for ($index = 0; $index -lt $blocks.Count; $index++) {
        [void]$lines.Add($blocks[$index].Title)
        for ($detailIndex = 0; $detailIndex -lt $allocations[$index]; $detailIndex++) {
            [void]$lines.Add('    ' + [string]$blocks[$index].Details[$detailIndex])
        }
    }
    if ($Snapshot.complete) {
        foreach ($summaryLine in $summaryLines) {
            [void]$lines.Add([string]$summaryLine)
        }
    }

    while ($lines.Count -gt $available) {
        $lines.RemoveAt($lines.Count - 1)
    }
    return $lines.ToArray()
}

function Get-AiqsChatLines {
    param(
        [object]$Display,
        [int]$Width
    )

    $lines = New-Object System.Collections.ArrayList
    if ($Width -lt 1) {
        $Width = 1
    }

    foreach ($entry in $Display) {
        $role = [string]$entry['Role']
        $prefix = ''
        switch ($role) {
            'user' { $prefix = 'You: ' }
            'assistant' { $prefix = 'AI: ' }
            'notice' { $prefix = '* ' }
            default { $prefix = '' }
        }
        $prefixWidth = Get-AiqsDisplayWidth -Text $prefix
        $contentWidth = [Math]::Max(1, $Width - $prefixWidth)
        $content = [string]$entry['Content']
        if ([bool]$entry['Streaming'] -and [string]::IsNullOrEmpty($content)) {
            $content = '...'
        }

        $paragraphs = [regex]::Split($content, "\r\n|\n|\r")
        $entryLineCount = 0
        foreach ($paragraph in $paragraphs) {
            $wrapped = @(Wrap-AiqsText -Text $paragraph -Width $contentWidth)
            foreach ($wrappedLine in $wrapped) {
                $line = [string]$wrappedLine
                if ($prefixWidth -gt 0) {
                    if ($entryLineCount -eq 0) {
                        $line = $prefix + $line
                    } else {
                        $line = (' ' * $prefixWidth) + $line
                    }
                }
                [void]$lines.Add($line)
                $entryLineCount++
            }
        }
        [void]$lines.Add('')
    }
    return $lines.ToArray()
}

function Render-AiqsSplitScreen {
    param(
        [hashtable]$Context,
        [hashtable]$Snapshot
    )

    $size = Get-AiqsConsoleSize
    $width = [int]$size.Width
    $height = [int]$size.Height
    if ($width -lt 40 -or $height -lt 10) {
        return $false
    }

    $usable = $width - 1
    $leftWidth = [int][Math]::Floor($usable * 0.6)
    if ($leftWidth -lt 20) {
        $leftWidth = 20
    }
    $rightWidth = $usable - $leftWidth - 1
    if ($rightWidth -lt 16) {
        $rightWidth = 16
        $leftWidth = $usable - $rightWidth - 1
        if ($leftWidth -lt 16) {
            $leftWidth = 16
        }
    }

    $leftInner = [Math]::Max(1, $leftWidth - 2)
    $rightInner = [Math]::Max(1, $rightWidth - 1)
    $panelLines = @(Get-AiqsPanelLines -Snapshot $Snapshot -Width $rightInner -Height ($height - 2))
    $allChatLines = @(Get-AiqsChatLines -Display $Context['Display'] -Width $leftInner)

    $chatRows = [Math]::Max(1, $height - 3)
    $chatLines = @()
    if ($allChatLines.Length -gt $chatRows) {
        $start = $allChatLines.Length - $chatRows
        for ($index = $start; $index -lt $allChatLines.Length; $index++) {
            $chatLines += [string]$allChatLines[$index]
        }
    } else {
        $chatLines = @($allChatLines)
    }

    for ($row = 0; $row -lt $height; $row++) {
        $leftText = ''
        $rightText = ''

        if ($row -eq 0) {
            $leftText = ' AI Quick Start | chat-only | /help /steps /exit'
            $rightText = ' SETUP PROGRESS'
        } elseif ($row -eq 1) {
            $leftText = ('-' * $leftWidth)
            $rightText = ('-' * $rightWidth)
        } elseif ($row -ge 2 -and $row -lt ($height - 1)) {
            $chatIndex = $row - 2
            if ($chatIndex -lt $chatLines.Length) {
                $leftText = [string]$chatLines[$chatIndex]
            }
            $panelIndex = $row - 2
            if ($panelIndex -lt $panelLines.Length) {
                $rightText = [string]$panelLines[$panelIndex]
            }
        } else {
            $tailWidth = [Math]::Max(1, $leftInner - 2)
            $bufferText = $Context['InputBuffer'].ToString()
            $visibleTail = Get-AiqsTextTailByWidth -Text $bufferText -Width $tailWidth
            $leftText = '> ' + $visibleTail
            $panelIndex = $row - 2
            if ($panelIndex -lt $panelLines.Length) {
                $rightText = [string]$panelLines[$panelIndex]
            }
        }

        $leftCell = Format-AiqsCell -Text $leftText -Width $leftWidth
        $rightCell = Format-AiqsCell -Text $rightText -Width $rightWidth
        try {
            [Console]::SetCursorPosition(0, $row)
            [Console]::Write($leftCell + '|' + $rightCell)
        } catch {
            return $false
        }
    }

    try {
        $tailWidth = [Math]::Max(1, $leftInner - 2)
        $bufferText = $Context['InputBuffer'].ToString()
        $visibleTail = Get-AiqsTextTailByWidth -Text $bufferText -Width $tailWidth
        $cursorColumn = 2 + (Get-AiqsDisplayWidth -Text $visibleTail)
        if ($cursorColumn -gt ($leftWidth - 1)) {
            $cursorColumn = $leftWidth - 1
        }
        [Console]::SetCursorPosition($cursorColumn, $height - 1)
    } catch {
    }
    return $true
}

function Add-AiqsNotice {
    param(
        [hashtable]$Context,
        [string]$Text
    )

    $secrets = @($Context['ApiKey'], $Context['TsAuthKey'])
    $safeText = Get-AiqsRedactedText -Text $Text -Secrets $secrets
    [void]$Context['Display'].Add(@{ Role = 'notice'; Content = $safeText; Streaming = $false })
    $Context['Dirty'] = $true
    if ([string]$Context['Mode'] -eq 'linear') {
        Write-Host ('* ' + $safeText)
    }
}

function Add-AiqsSummaryToDisplay {
    param(
        [hashtable]$Context,
        [hashtable]$Snapshot
    )

    if ([bool]$Context['SummaryAppended'] -or -not [bool]$Snapshot.complete) {
        return $false
    }

    $block = [string]$Snapshot.summary.block
    if ([string]::IsNullOrWhiteSpace($block)) {
        $block = 'Connection summary unavailable.'
    }
    $secrets = @($Context['ApiKey'], $Context['TsAuthKey'])
    $block = Get-AiqsRedactedText -Text $block -Secrets $secrets
    [void]$Context['Display'].Add(@{ Role = 'summary'; Content = $block; Streaming = $false })
    $Context['SummaryAppended'] = $true
    $Context['Dirty'] = $true
    return $true
}

function Get-AiqsHelpText {
    return @(
        'Commands:',
        '  /help   Show this help',
        '  /clear  Clear conversation history',
        '  /steps  Show current setup steps and summary',
        '  /exit   Exit chat',
        '  /quit   Exit chat',
        'Chat cannot execute local commands; setup runs separately.'
    ) -join [Environment]::NewLine
}

function Get-AiqsStepsText {
    param(
        [object]$State,
        [object[]]$Secrets = @()
    )

    $snapshot = Get-AiqsSnapshot -State $State
    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add('Setup steps:')
    for ($index = 0; $index -lt $snapshot.steps.Length; $index++) {
        $step = $snapshot.steps[$index]
        $detail = Get-AiqsRedactedText -Text ([string]$step.detail) -Secrets $Secrets
        $detail = [regex]::Replace($detail, '\r?\n', ' ')
        [void]$lines.Add((Get-AiqsStateMarker -StepState ([string]$step.state)) + ' ' + ($index + 1) + '. ' + [string]$step.name + ' - ' + $detail)
    }
    if ($snapshot.complete -and -not [string]::IsNullOrWhiteSpace([string]$snapshot.summary.block)) {
        [void]$lines.Add('')
        [void]$lines.Add((Get-AiqsRedactedText -Text ([string]$snapshot.summary.block) -Secrets $Secrets))
    }
    return ($lines.ToArray() -join [Environment]::NewLine)
}

function Get-AiqsSystemPrompt {
    param(
        [object]$State,
        [object[]]$Secrets = @()
    )

    $snapshot = Get-AiqsSnapshot -State $State
    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add('You are the AI Quick Start chat assistant.')
    [void]$lines.Add('You are chat-only. You cannot execute commands, inspect files or the computer, or change setup.')
    [void]$lines.Add('Use only the setup snapshot below when answering setup progress questions. If a value is unavailable, say so.')
    [void]$lines.Add('')
    [void]$lines.Add('Current setup snapshot:')
    for ($index = 0; $index -lt $snapshot.steps.Length; $index++) {
        $step = $snapshot.steps[$index]
        $detail = Get-AiqsRedactedText -Text ([string]$step.detail) -Secrets $Secrets
        $detail = [regex]::Replace($detail, '\r?\n', ' ')
        [void]$lines.Add(($index + 1) + '. ' + [string]$step.name + ': ' + [string]$step.state + ' - ' + $detail)
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$snapshot.summary.block)) {
        [void]$lines.Add('')
        [void]$lines.Add((Get-AiqsRedactedText -Text ([string]$snapshot.summary.block) -Secrets $Secrets))
    }
    [void]$lines.Add('')
    [void]$lines.Add('Do not claim to have performed actions or accessed anything outside this conversation.')
    return ($lines.ToArray() -join "`n")
}

function Update-AiqsUiDuringWork {
    param([hashtable]$Ui)

    if ($null -eq $Ui) {
        return
    }
    Sync-AiqsWorkerState -State $Ui['State'] -Worker $Ui['Worker'] -Secrets @($Ui['ApiKey'], $Ui['TsAuthKey'])
    $snapshot = Get-AiqsSnapshot -State $Ui['State']
    if ([bool]$snapshot.complete) {
        [void](Add-AiqsSummaryToDisplay -Context $Ui -Snapshot $snapshot)
    }
    if ([int]$snapshot.version -ne [int]$Ui['LastVersion']) {
        $Ui['LastVersion'] = [int]$snapshot.version
        $Ui['Dirty'] = $true
    }

    if ([string]$Ui['Mode'] -ne 'split') {
        return
    }

    if (-not (Test-AiqsCanUseSplit)) {
        $Ui['ForceLinear'] = $true
        return
    }

    Read-AiqsConsoleInput -Ui $Ui
    if ([bool]$Ui['Dirty']) {
        $now = [DateTime]::UtcNow
        $lastRender = [DateTime]$Ui['LastRender']
        if (($now - $lastRender).TotalMilliseconds -ge 60) {
            $rendered = Render-AiqsSplitScreen -Context $Ui -Snapshot $snapshot
            $Ui['LastRender'] = $now
            $Ui['Dirty'] = $false
            if (-not $rendered) {
                $Ui['ForceLinear'] = $true
            }
        }
    }
}

function Read-AiqsConsoleInput {
    param([hashtable]$Ui)

    try {
        while ([Console]::KeyAvailable) {
            $key = [Console]::ReadKey($true)
            if (($key.Modifiers -band [ConsoleModifiers]::Control) -and $key.Key -eq [ConsoleKey]::C) {
                $Ui['ExitRequested'] = $true
                return
            }
            if ($key.Key -eq [ConsoleKey]::Enter) {
                $Ui['PendingSubmit'] = $true
                $Ui['Dirty'] = $true
                continue
            }
            if ($key.Key -eq [ConsoleKey]::Backspace) {
                $text = $Ui['InputBuffer'].ToString()
                if ($text.Length -gt 0) {
                    $cut = 1
                    if ($text.Length -ge 2 -and
                        [char]::IsLowSurrogate($text[$text.Length - 1]) -and
                        [char]::IsHighSurrogate($text[$text.Length - 2])) {
                        $cut = 2
                    }
                    $newText = $text.Substring(0, $text.Length - $cut)
                    $Ui['InputBuffer'].Length = 0
                    [void]$Ui['InputBuffer'].Append($newText)
                    $Ui['Dirty'] = $true
                }
                continue
            }

            $character = $key.KeyChar
            if ($character -ne [char]0 -and -not [char]::IsControl($character)) {
                [void]$Ui['InputBuffer'].Append($character)
                $Ui['Dirty'] = $true
            }
        }
    } catch {
    }
}

function Invoke-AiqsChatRequest {
    param(
        [hashtable]$Context,
        [hashtable]$AssistantEntry
    )

    $secrets = @($Context['ApiKey'], $Context['TsAuthKey'])
    if ([string]::IsNullOrWhiteSpace([string]$Context['ApiKey'])) {
        [void]$Context['Display'].Remove($AssistantEntry)
        Add-AiqsNotice -Context $Context -Text 'Chat error: AIQS_API_KEY is not set. Setup can continue, but chat requests cannot be sent.'
        return
    }

    $messages = New-Object System.Collections.ArrayList
    [void]$messages.Add([ordered]@{
        role = 'system'
        content = (Get-AiqsSystemPrompt -State $Context['State'] -Secrets $secrets)
    })
    foreach ($message in $Context['History']) {
        [void]$messages.Add([ordered]@{
            role = [string]$message['role']
            content = [string]$message['content']
        })
    }
    $messageArray = [object[]]$messages.ToArray()
    $payload = [ordered]@{
        model = $chatModel
        messages = $messageArray
        stream = $true
    }
    $jsonBody = ConvertTo-Json -InputObject $payload -Depth 10 -Compress
    $utf8 = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
    $bodyBytes = $utf8.GetBytes($jsonBody)

    [Net.HttpWebRequest]$request = [Net.WebRequest]::Create($chatEndpoint)
    $request.Method = 'POST'
    $request.ContentType = 'application/json; charset=utf-8'
    $request.Accept = 'text/event-stream'
    $request.Headers.Add('Authorization', 'Bearer ' + [string]$Context['ApiKey'])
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

    $response = $null
    $responseStream = $null
    $reader = $null
    $rawContent = New-Object System.Text.StringBuilder
    $printedAny = $false
    $printedSafeLength = 0

    try {
        try {
            $responseResult = $request.BeginGetResponse($null, $null)
            $headerWaitStarted = [DateTime]::UtcNow
            while (-not $responseResult.IsCompleted) {
                Update-AiqsUiDuringWork -Ui $Context
                if ([bool]$Context['ExitRequested']) {
                    try {
                        $request.Abort()
                    } catch {
                    }
                    return
                }
                if (([DateTime]::UtcNow - $headerWaitStarted).TotalSeconds -ge 120) {
                    try {
                        $request.Abort()
                    } catch {
                    }
                    throw 'Chat request timed out while waiting for response headers.'
                }
                Start-Sleep -Milliseconds 40
            }
            $response = $request.EndGetResponse($responseResult)
        } catch [System.Net.WebException] {
            $errorText = [string]$_.Exception.Message
            $errorResponse = $_.Exception.Response
            if ($null -ne $errorResponse) {
                try {
                    $errorStream = $errorResponse.GetResponseStream()
                    if ($null -ne $errorStream) {
                        $errorReader = New-Object -TypeName System.IO.StreamReader -ArgumentList @($errorStream, $utf8)
                        $errorBody = $errorReader.ReadToEnd()
                        $errorReader.Dispose()
                        if (-not [string]::IsNullOrWhiteSpace($errorBody)) {
                            if ($errorBody.Length -gt 800) {
                                $errorBody = $errorBody.Substring(0, 800)
                            }
                            $errorText += ' | ' + $errorBody
                        }
                    }
                } catch {
                }
            }
            throw (Get-AiqsRedactedText -Text $errorText -Secrets $secrets)
        }

        $responseStream = $response.GetResponseStream()
        $contentType = ''
        try {
            $contentType = [string]$response.ContentType
        } catch {
            $contentType = ''
        }

        if ($contentType -notmatch 'text/event-stream') {
            $reader = New-Object -TypeName System.IO.StreamReader -ArgumentList @($responseStream, $utf8)
            $responseBody = $reader.ReadToEnd()
            $parsed = $null
            try {
                $parsed = $responseBody | ConvertFrom-Json -ErrorAction Stop
            } catch {
                throw ('Chat response was not valid JSON: ' + $_.Exception.Message)
            }
            if ($null -ne $parsed -and $null -ne $parsed.error -and -not [string]::IsNullOrWhiteSpace([string]$parsed.error.message)) {
                throw ([string]$parsed.error.message)
            }
            $assistantText = ''
            if ($null -ne $parsed -and $null -ne $parsed.choices -and @($parsed.choices).Count -gt 0) {
                $choice = @($parsed.choices)[0]
                if ($null -ne $choice.message -and $null -ne $choice.message.content) {
                    $assistantText = [string]$choice.message.content
                } elseif ($null -ne $choice.delta -and $null -ne $choice.delta.content) {
                    $assistantText = [string]$choice.delta.content
                }
            }
            if ([string]::IsNullOrEmpty($assistantText)) {
                throw 'The server returned no content.'
            }
            $safeText = Get-AiqsRedactedText -Text $assistantText -Secrets $secrets
            $AssistantEntry['Content'] = $safeText
            $AssistantEntry['Streaming'] = $false
            [void]$Context['History'].Add(@{ role = 'assistant'; content = $safeText })
            if ([string]$Context['Mode'] -eq 'linear') {
                Write-Host ('AI: ' + $safeText)
            }
            $Context['Dirty'] = $true
            return
        }

        $reader = New-Object -TypeName System.IO.StreamReader -ArgumentList @($responseStream, $utf8)
        while ($true) {
            $lineTask = $reader.ReadLineAsync()
            $lineWaitStarted = [DateTime]::UtcNow
            while (-not $lineTask.IsCompleted) {
                Update-AiqsUiDuringWork -Ui $Context
                if ([bool]$Context['ExitRequested']) {
                    return
                }
                if (([DateTime]::UtcNow - $lineWaitStarted).TotalSeconds -ge 120) {
                    throw 'Chat response timed out while waiting for the next stream line.'
                }
                Start-Sleep -Milliseconds 40
            }

            $line = $lineTask.GetAwaiter().GetResult()
            if ($null -eq $line) {
                break
            }

            $trimmed = $line.Trim()
            if ($trimmed.Length -eq 0) {
                continue
            }
            if (-not $trimmed.StartsWith('data:', [System.StringComparison]::Ordinal)) {
                continue
            }
            $data = $trimmed.Substring(5).Trim()
            if ($data.Length -eq 0) {
                continue
            }
            if ($data -ceq '[DONE]') {
                break
            }

            $eventData = $null
            try {
                $eventData = $data | ConvertFrom-Json -ErrorAction Stop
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
            $delta = $choices[0].delta
            if ($null -eq $delta -or $null -eq $delta.content) {
                continue
            }

            $chunk = [string]$delta.content
            if ($chunk.Length -eq 0) {
                continue
            }

            [void]$rawContent.Append($chunk)
            $safeContent = Get-AiqsRedactedText -Text $rawContent.ToString() -Secrets $secrets
            $AssistantEntry['Content'] = $safeContent
            $AssistantEntry['Streaming'] = $true

            if ([string]$Context['Mode'] -eq 'linear') {
                if (-not $printedAny) {
                    [Console]::Write('AI: ')
                    $printedAny = $true
                }
                if ($safeContent.Length -gt $printedSafeLength) {
                    [Console]::Write($safeContent.Substring($printedSafeLength))
                    $printedSafeLength = $safeContent.Length
                }
            }

            $Context['Dirty'] = $true
            Update-AiqsUiDuringWork -Ui $Context
        }

        $finalSafeContent = Get-AiqsRedactedText -Text $rawContent.ToString() -Secrets $secrets
        if ([string]::IsNullOrEmpty($finalSafeContent)) {
            [void]$Context['Display'].Remove($AssistantEntry)
            Add-AiqsNotice -Context $Context -Text 'The model returned no content.'
        } else {
            $AssistantEntry['Content'] = $finalSafeContent
            $AssistantEntry['Streaming'] = $false
            [void]$Context['History'].Add(@{ role = 'assistant'; content = $finalSafeContent })
            if ([string]$Context['Mode'] -eq 'linear') {
                if ($printedAny) {
                    [Console]::WriteLine()
                } else {
                    Write-Host ('AI: ' + $finalSafeContent)
                }
            }
        }
        $Context['Dirty'] = $true
    } catch {
        $safeError = Get-AiqsRedactedText -Text $_.Exception.Message -Secrets $secrets
        if ($rawContent.Length -gt 0) {
            $partial = Get-AiqsRedactedText -Text $rawContent.ToString() -Secrets $secrets
            $AssistantEntry['Content'] = $partial
            $AssistantEntry['Streaming'] = $false
            [void]$Context['History'].Add(@{ role = 'assistant'; content = $partial })
            if ([string]$Context['Mode'] -eq 'linear' -and $printedAny) {
                [Console]::WriteLine()
            }
        } else {
            [void]$Context['Display'].Remove($AssistantEntry)
            if ([string]$Context['Mode'] -eq 'linear' -and $printedAny) {
                [Console]::WriteLine()
            }
        }
        Add-AiqsNotice -Context $Context -Text ('Chat error: ' + $safeError)
        $Context['Dirty'] = $true
    } finally {
        if ($null -ne $reader) {
            try {
                $reader.Dispose()
            } catch {
            }
        }
        if ($null -ne $responseStream) {
            try {
                $responseStream.Dispose()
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

function Invoke-AiqsProcessInput {
    param(
        [hashtable]$Context,
        [string]$Text
    )

    $trimmed = $Text.Trim()
    $lower = $trimmed.ToLowerInvariant()
    $secrets = @($Context['ApiKey'], $Context['TsAuthKey'])

    if ($lower -eq '/exit' -or $lower -eq '/quit') {
        $Context['ExitRequested'] = $true
        return $true
    }
    if ($lower -eq '/help') {
        Add-AiqsNotice -Context $Context -Text (Get-AiqsHelpText)
        return $false
    }
    if ($lower -eq '/clear') {
        $Context['History'].Clear()
        $Context['Display'].Clear()
        Add-AiqsNotice -Context $Context -Text 'Conversation cleared.'
        $Context['Dirty'] = $true
        return $false
    }
    if ($lower -eq '/steps') {
        $stepsText = Get-AiqsStepsText -State $Context['State'] -Secrets $secrets
        Add-AiqsNotice -Context $Context -Text $stepsText
        return $false
    }
    if ($trimmed.StartsWith('/', [System.StringComparison]::Ordinal)) {
        $safeCommand = Get-AiqsRedactedText -Text $trimmed -Secrets $secrets
        Add-AiqsNotice -Context $Context -Text ('Unknown command: ' + $safeCommand + '. Type /help for available commands.')
        return $false
    }

    $safeUserText = Get-AiqsRedactedText -Text $Text -Secrets $secrets
    [void]$Context['History'].Add(@{ role = 'user'; content = $safeUserText })
    [void]$Context['Display'].Add(@{ Role = 'user'; Content = $safeUserText; Streaming = $false })
    $assistantEntry = @{ Role = 'assistant'; Content = ''; Streaming = $true }
    [void]$Context['Display'].Add($assistantEntry)
    $Context['Dirty'] = $true

    try {
        Invoke-AiqsChatRequest -Context $Context -AssistantEntry $assistantEntry
    } catch {
        $safeError = Get-AiqsRedactedText -Text $_.Exception.Message -Secrets $secrets
        [void]$Context['Display'].Remove($assistantEntry)
        Add-AiqsNotice -Context $Context -Text ('Chat error: ' + $safeError)
    }
    return $false
}

function Write-AiqsLinearChanges {
    param(
        [object]$State,
        [hashtable]$Printed,
        [object[]]$Secrets = @(),
        [switch]$ForceAll
    )

    $snapshot = Get-AiqsSnapshot -State $State
    for ($index = 0; $index -lt $snapshot.steps.Length; $index++) {
        $step = $snapshot.steps[$index]
        $stateKey = [string]$index
        $value = [string]$step.state + '|' + [string]$step.detail
        $previous = ''
        if ($Printed.ContainsKey($stateKey)) {
            $previous = [string]$Printed[$stateKey]
        }
        if ($ForceAll -or $previous -ne $value) {
            $detail = Get-AiqsRedactedText -Text ([string]$step.detail) -Secrets $Secrets
            $detail = [regex]::Replace($detail, '\r?\n', ' ')
            Write-Host ((Get-AiqsStateMarker -StepState ([string]$step.state)) + ' ' + ($index + 1) + '. ' + [string]$step.name + ' - ' + $detail)
            $Printed[$stateKey] = $value
        }
    }

    if ([bool]$snapshot.complete -and -not $Printed.ContainsKey('__summary')) {
        $block = Get-AiqsRedactedText -Text ([string]$snapshot.summary.block) -Secrets $Secrets
        if (-not [string]::IsNullOrWhiteSpace($block)) {
            Write-Host ''
            Write-Host $block
            Write-Host ''
        }
        $Printed['__summary'] = $true
    }
    return $snapshot
}

function Update-AiqsLinearContext {
    param([hashtable]$Context)

    $secrets = @($Context['ApiKey'], $Context['TsAuthKey'])
    Sync-AiqsWorkerState -State $Context['State'] -Worker $Context['Worker'] -Secrets $secrets
    $snapshot = Write-AiqsLinearChanges -State $Context['State'] -Printed $Context['PrintedSteps'] -Secrets $secrets
    [void](Add-AiqsSummaryToDisplay -Context $Context -Snapshot $snapshot)
}

function Invoke-AiqsSplitChat {
    param([hashtable]$Context)

    $Context['Mode'] = 'split'
    $Context['ForceLinear'] = $false
    $restoreConsole = $false
    try {
        try {
            [Console]::TreatControlCAsInput = $true
            $restoreConsole = $true
        } catch {
        }
        try {
            [Console]::CursorVisible = $true
        } catch {
        }
        try {
            [Console]::Clear()
        } catch {
        }

        $snapshot = Get-AiqsSnapshot -State $Context['State']
        $Context['LastVersion'] = [int]$snapshot.version
        if (-not (Render-AiqsSplitScreen -Context $Context -Snapshot $snapshot)) {
            return $true
        }
        $Context['LastRender'] = [DateTime]::UtcNow
        $Context['Dirty'] = $false

        while (-not [bool]$Context['ExitRequested']) {
            Update-AiqsUiDuringWork -Ui $Context
            if ([bool]$Context['ExitRequested']) {
                break
            }
            if ([bool]$Context['ForceLinear']) {
                return $true
            }

            if ([bool]$Context['PendingSubmit']) {
                $Context['PendingSubmit'] = $false
                $text = $Context['InputBuffer'].ToString()
                $Context['InputBuffer'].Length = 0
                $Context['Dirty'] = $true
                if (-not [string]::IsNullOrWhiteSpace($text)) {
                    if (Invoke-AiqsProcessInput -Context $Context -Text $text) {
                        $Context['ExitRequested'] = $true
                        break
                    }
                }
            }

            Start-Sleep -Milliseconds 25
        }
        return $false
    } finally {
        if ($restoreConsole) {
            try {
                [Console]::TreatControlCAsInput = $false
            } catch {
            }
        }
        try {
            [Console]::CursorVisible = $true
        } catch {
        }
        try {
            [Console]::WriteLine()
        } catch {
        }
    }
}

function Invoke-AiqsLinearChat {
    param([hashtable]$Context)

    $Context['Mode'] = 'linear'
    $secrets = @($Context['ApiKey'], $Context['TsAuthKey'])
    Write-Host ''
    Write-Host 'AI Quick Start chat (linear mode). Setup runs in the background when available.'
    Write-Host 'Chat cannot execute local commands. Type /help for commands.'
    Write-Host ''

    $snapshot = Write-AiqsLinearChanges -State $Context['State'] -Printed $Context['PrintedSteps'] -Secrets $secrets -ForceAll
    [void](Add-AiqsSummaryToDisplay -Context $Context -Snapshot $snapshot)

    while (-not [bool]$Context['ExitRequested']) {
        Update-AiqsLinearContext -Context $Context
        try {
            $line = Read-Host 'You'
        } catch {
            break
        }
        if ($null -eq $line) {
            break
        }
        if ([string]::IsNullOrWhiteSpace($line)) {
            continue
        }
        if (Invoke-AiqsProcessInput -Context $Context -Text $line) {
            break
        }
        Update-AiqsLinearContext -Context $Context
    }
}

function New-AiqsChatContext {
    param(
        [object]$State,
        [hashtable]$Worker,
        [string]$ApiKey,
        [string]$TsAuthKey
    )

    $display = New-Object System.Collections.ArrayList
    [void]$display.Add(@{ Role = 'notice'; Content = 'AI Quick Start chat is ready. Setup runs in the background when available.'; Streaming = $false })
    [void]$display.Add(@{ Role = 'notice'; Content = 'Chat is text-only. Type /help for commands.'; Streaming = $false })
    if ([string]::IsNullOrWhiteSpace($ApiKey)) {
        [void]$display.Add(@{ Role = 'notice'; Content = 'AIQS_API_KEY is not set; chat requests will fail, but setup can continue.'; Streaming = $false })
    }

    return @{
        State = $State
        Worker = $Worker
        ApiKey = $ApiKey
        TsAuthKey = $TsAuthKey
        Display = $display
        History = (New-Object System.Collections.ArrayList)
        InputBuffer = (New-Object System.Text.StringBuilder)
        ExitRequested = $false
        PendingSubmit = $false
        SummaryAppended = $false
        LastVersion = -1
        Dirty = $true
        LastRender = [DateTime]::MinValue
        PrintedSteps = @{}
        Mode = 'linear'
        ForceLinear = $false
    }
}

function Invoke-AiqsNonInteractiveSetup {
    param(
        [object]$State,
        [hashtable]$Worker,
        [object[]]$Secrets = @()
    )

    $printed = @{}
    if ($null -ne $Worker) {
        while ($true) {
            Sync-AiqsWorkerState -State $State -Worker $Worker -Secrets $Secrets
            $forceFirst = ($printed.Count -eq 0)
            $snapshot = Write-AiqsLinearChanges -State $State -Printed $printed -Secrets $Secrets -ForceAll:$forceFirst
            if ([bool]$snapshot.complete) {
                Wait-AiqsWorkerCompletion -Worker $Worker -TimeoutMs 5000 -Secrets $Secrets
                Write-AiqsLinearChanges -State $State -Printed $printed -Secrets $Secrets | Out-Null
                return $snapshot
            }
            if ($Worker['Handle'].IsCompleted) {
                [void](Complete-AiqsWorker -Worker $Worker -Secrets $Secrets)
                $snapshot = Get-AiqsSnapshot -State $State
                if (-not [bool]$snapshot.complete) {
                    Set-AiqsStateAborted -State $State -Message 'Setup worker ended without completing.' -Secrets $Secrets
                    $snapshot = Get-AiqsSnapshot -State $State
                }
                [void](Write-AiqsLinearChanges -State $State -Printed $printed -Secrets $Secrets)
                return $snapshot
            }
            Start-Sleep -Milliseconds 100
        }
    }

    return (Write-AiqsLinearChanges -State $State -Printed $printed -Secrets $Secrets -ForceAll)
}

try {
    $handoff = $false
    $isAdmin = $false

    if (-not $isNonInteractive -and -not $isDryRun) {
        $isAdmin = Test-AiqsIsAdministrator
        if (-not $isAdmin) {
            $handoff = $true
            if ($elevationAttempted -ne '1') {
                Write-Host 'Administrator rights are needed to install Tailscale and OpenSSH Server; Windows will ask once.'
                Remove-AiqsEnvSecrets

                try {
                    $escapedApiKey = $apiKey.Replace("'", "''")
                    $escapedTsAuthKey = $tsAuthKey.Replace("'", "''")
                    $innerLines = New-Object System.Collections.ArrayList
                    [void]$innerLines.Add("`$env:AIQS_API_KEY = '" + $escapedApiKey + "'")
                    [void]$innerLines.Add("`$env:AIQS_TS_AUTHKEY = '" + $escapedTsAuthKey + "'")
                    [void]$innerLines.Add("`$env:AIQS_ELEVATION_ATTEMPTED = '1'")
                    if ($isDryRun) {
                        [void]$innerLines.Add("`$env:AIQS_DRYRUN = '1'")
                    }
                    if ($isNonInteractive) {
                        [void]$innerLines.Add("`$env:AIQS_NONINTERACTIVE = '1'")
                    }
                    [void]$innerLines.Add("irm '" + $canonicalScriptUrl + "' | iex")
                    $innerScript = $innerLines.ToArray() -join "`r`n"
                    $encodedCommand = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($innerScript))

                    $launchArguments = '-NoProfile -ExecutionPolicy Bypass -EncodedCommand ' + $encodedCommand
                    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $launchArguments -ErrorAction Stop | Out-Null
                    Write-Host 'Handed off to the elevated PowerShell window. You can close this window.'
                    $exitCode = 0
                } catch {
                    Write-Host 'Elevation was cancelled, UAC was declined, or elevation failed. No changes were made.'
                    $exitCode = 1
                }
            } else {
                Remove-AiqsEnvSecrets
                Write-Host 'Administrator rights are still unavailable after the UAC handoff; setup will not continue.'
                $exitCode = 1
            }
        }
    }

    if (-not $handoff) {
        Remove-AiqsEnvSecrets

        $state = New-AiqsState

        if ($isDryRun -or $isNonInteractive) {
            try {
                $worker = Start-AiqsSetupWorker -State $state -ApiKey $apiKey -TsAuthKey $tsAuthKey -DryRun $isDryRun -NonInteractive $isNonInteractive -AlreadyCheckedAdmin $false
            } catch {
                $worker = $null
                Invoke-AiqsSetupWorker -State $state -ApiKey $apiKey -TsAuthKey $tsAuthKey -DryRun $isDryRun -NonInteractive $isNonInteractive -AlreadyCheckedAdmin $false
            }

            $printSecrets = @()
            if (-not $isDryRun) {
                $printSecrets = @($apiKey, $tsAuthKey)
            }
            $finalSnapshot = Invoke-AiqsNonInteractiveSetup -State $state -Worker $worker -Secrets $printSecrets

            if ($isDryRun) {
                Write-Host 'Dry run complete. No changes were made.'
                $exitCode = 0
            } else {
                $requiredOk = $true
                for ($index = 0; $index -lt 5; $index++) {
                    if ($finalSnapshot.steps[$index].state -notin @('done', 'skipped')) {
                        $requiredOk = $false
                    }
                }
                if ([bool]$finalSnapshot.success -and $requiredOk) {
                    Write-Host 'Setup succeeded.'
                    $exitCode = 0
                } else {
                    Write-Host 'Setup failed. One or more required steps did not complete.'
                    $exitCode = 1
                }
            }
        } else {
            try {
                $worker = Start-AiqsSetupWorker -State $state -ApiKey $apiKey -TsAuthKey $tsAuthKey -DryRun $false -NonInteractive $false -AlreadyCheckedAdmin $true
            } catch {
                $worker = $null
                Write-Host 'Background setup runspace could not start; running setup synchronously before chat.'
                Invoke-AiqsSetupWorker -State $state -ApiKey $apiKey -TsAuthKey $tsAuthKey -DryRun $false -NonInteractive $false -AlreadyCheckedAdmin $true
            }

            try {
                $utf8 = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
                if (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected) {
                    [Console]::InputEncoding = $utf8
                    [Console]::OutputEncoding = $utf8
                }
            } catch {
            }
            try {
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            } catch {
            }

            $context = New-AiqsChatContext -State $state -Worker $worker -ApiKey $apiKey -TsAuthKey $tsAuthKey
            if (Test-AiqsCanUseSplit) {
                $convertToLinear = Invoke-AiqsSplitChat -Context $context
                if ($convertToLinear -and -not [bool]$context['ExitRequested']) {
                    Invoke-AiqsLinearChat -Context $context
                }
            } else {
                Invoke-AiqsLinearChat -Context $context
            }
            $exitCode = 0
        }
    }
} catch {
    $safeError = Get-AiqsRedactedText -Text $_.Exception.Message -Secrets @($apiKey, $tsAuthKey)
    Write-Host ('AI Quick Start failed: ' + $safeError)
    $exitCode = 1
} finally {
    Stop-AiqsWorker -Worker $worker -Secrets @($apiKey, $tsAuthKey)
    Scrub-AiqsHistoryFile -Secrets @($apiKey, $tsAuthKey)
    Remove-AiqsEnvSecrets
    if ($null -ne $context) {
        try {
            $context['ApiKey'] = $null
            $context['TsAuthKey'] = $null
            $context['History'].Clear()
            $context['Display'].Clear()
            $context['InputBuffer'].Length = 0
        } catch {
        }
    }
    $apiKey = $null
    $tsAuthKey = $null
    $context = $null
    $innerScript = $null
    $innerLines = $null
    $encodedCommand = $null
    $launchArguments = $null
    $escapedApiKey = $null
    $escapedTsAuthKey = $null
    $worker = $null
}

if ($isDryRun) {
    $exitCode = 0
}

if ($scriptFileMode -and ($isDryRun -or $isNonInteractive)) {
    $global:LASTEXITCODE = $exitCode
    exit $exitCode
}

$global:LASTEXITCODE = $exitCode
return
