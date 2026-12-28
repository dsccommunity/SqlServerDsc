[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscMailServer' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $accountName = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailAccount -ServerObject $server -Name $accountName -EmailAddress alerts@example.org -MailServerName smtp.example.org -Force -ErrorAction 'Stop'
    }

    It 'Should update a Database Mail SMTP server' {
        $account = Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop'
        $smtpCredential = [PSCredential]::new('sender', (ConvertTo-SecureString -String ([guid]::NewGuid().ToString()) -AsPlainText -Force))
        $account | Set-SqlDscMailServer -Authentication Basic -SmtpCredential $smtpCredential -EnableSsl -Force -ErrorAction 'Stop'
        $account | Set-SqlDscMailServer -MailServerName smtp2.example.org -TcpPort 587 -Force -ErrorAction 'Stop'

        $result = $account | Get-SqlDscMailServer -ErrorAction 'Stop'
        $result.Name | Should-Be 'smtp2.example.org'
        $result.Port | Should-Be 587
        $result.EnableSsl | Should-BeTrue
        $result.UserName | Should-Be 'sender'

        $account | Set-SqlDscMailServer -Authentication Windows -Force -ErrorAction 'Stop'
        ($account | Get-SqlDscMailServer -ErrorAction 'Stop').UseDefaultCredentials | Should-BeTrue

        $account | Set-SqlDscMailServer -Authentication Anonymous -EnableSsl:$false -Force -ErrorAction 'Stop'
        $result = $account | Get-SqlDscMailServer -ErrorAction 'Stop'
        $result.UseDefaultCredentials | Should-BeFalse
        $result.EnableSsl | Should-BeFalse
        [System.String]::IsNullOrEmpty($result.UserName) | Should-BeTrue
    }

    Context 'When Database Mail sends through a local SMTP server that requires authentication' {
        BeforeDiscovery {
            $rejections = @(
                @{
                    Reason        = 'no credentials'
                    WrongPassword = $false
                }
                @{
                    Reason        = 'an incorrect password'
                    WrongPassword = $true
                }
            )

            $deliveryCases = @(
                @{
                    Scenario   = 'the control account has its original settings'
                    ChangePort = $false
                }
                @{
                    Scenario   = 'only the port changes before the first send'
                    ChangePort = $true
                }
            )
        }

        BeforeAll {
            $directory = $env:SqlDscMailpitDirectory
            $smtpPort = 1025
            $httpPort = 8025
            $api = "http://127.0.0.1:$httpPort"
            $smtpCredentials = foreach ($index in 1..2)
            {
                $userName = 'sender{0}-{1}' -f $index, [System.Guid]::NewGuid().ToString('N')
                $secret = ConvertTo-SecureString -String ([System.Guid]::NewGuid().ToString('N')) -AsPlainText -Force
                [System.Management.Automation.PSCredential]::new($userName, $secret)
            }

            # Keep SMTP secrets out of the parent environment, process arguments and CI output.
            $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
            $startInfo.FileName = Join-Path -Path $directory -ChildPath 'mailpit.exe'
            $startInfo.UseShellExecute = $false
            $startInfo.CreateNoWindow = $true
            $startInfo.RedirectStandardOutput = $true
            $startInfo.RedirectStandardError = $true
            $startInfo.Arguments = @(
                "--smtp 127.0.0.1:$smtpPort"
                "--listen 127.0.0.1:$httpPort"
                '--smtp-auth-allow-insecure'
                '--disable-version-check'
                '--quiet'
                ('--database "{0}"' -f (Join-Path -Path $directory -ChildPath 'mailpit.db'))
            ) -join ' '

            # Do not inherit any Mailpit forwarding, relay or authentication settings.
            foreach ($key in @($startInfo.EnvironmentVariables.Keys) -like 'MP_*')
            {
                $startInfo.EnvironmentVariables.Remove($key)
            }

            $startInfo.EnvironmentVariables['MP_SMTP_AUTH'] = ($smtpCredentials | ForEach-Object {
                '{0}:{1}' -f $_.UserName, $_.GetNetworkCredential().Password
            }) -join "`n"

            $mailpit = [System.Diagnostics.Process]::Start($startInfo)
            $startInfo.EnvironmentVariables.Remove('MP_SMTP_AUTH')
            $mailpit.BeginOutputReadLine()
            $mailpit.BeginErrorReadLine()

            # Wait even if a Pester filter selects only a delivery test.
            $mailpitReady = $false
            $startupTimer = [System.Diagnostics.Stopwatch]::StartNew()
            while (-not $mailpit.HasExited -and $startupTimer.Elapsed.TotalSeconds -lt 30)
            {
                try
                {
                    $null = Invoke-RestMethod -Uri "$api/readyz" -TimeoutSec 2 -UseBasicParsing -ErrorAction 'Stop'
                    $mailpitReady = $startupTimer.Elapsed.TotalSeconds -le 30
                    break
                }
                catch
                {
                    Start-Sleep -Milliseconds 250
                }
            }

            # Check ownership again before each send, even if Pester skips the listener test.
            $testMailpitListeners = {
                if ($mailpit.HasExited)
                {
                    return $false
                }

                $listeners = @(Get-NetTCPConnection -OwningProcess $mailpit.Id -State Listen -ErrorAction 'Stop')
                $localPorts = @($listeners | Where-Object -Property LocalAddress -EQ '127.0.0.1').LocalPort

                return $listeners.Count -eq 2 -and $smtpPort -in $localPorts -and $httpPort -in $localPorts
            }

            $mailOption = @{
                ServerObject = $server
                Name         = 'Database Mail XPs'
                ErrorAction  = 'Stop'
            }

            $initialMailXps = (Get-SqlDscConfigurationOption @mailOption).RunValue
            if ($initialMailXps -eq 0)
            {
                Set-SqlDscConfigurationOption @mailOption -Value 1 -Force
            }
        }

        It 'Should have a running Mailpit process' {
            $mailpit.HasExited | Should-BeFalse -Because 'the SMTP and HTTP servers run in this process'
        }

        It 'Should have a responsive Mailpit API within 30 seconds' {
            $mailpitReady | Should-BeTrue -Because 'the delivery tests use the Mailpit API to verify receipt'
        }

        It 'Should listen exclusively on the expected loopback ports' {
            & $testMailpitListeners | Should-BeTrue -Because 'only Mailpit should listen on 127.0.0.1 ports 1025 and 8025'
        }

        It 'Should have Database Mail XPs enabled' {
            $option = Get-SqlDscConfigurationOption @mailOption -Refresh
            $option.RunValue | Should-Be 1 -Because 'SQL Server needs Database Mail XPs to send messages'
        }

        It 'Should reject a message with <Reason>' -ForEach $rejections {
            ($mailpitReady -and (& $testMailpitListeners)) |
                Should-BeTrue -Because 'only the local Mailpit process may receive the SMTP request' -ErrorAction 'Stop'

            # Require an SMTP authentication error. A connection failure cannot pass this control.
            $client = [System.Net.Mail.SmtpClient]::new('127.0.0.1', $smtpPort)
            $client.Timeout = 5000
            $client.UseDefaultCredentials = $false
            if ($WrongPassword)
            {
                $client.Credentials = [System.Net.NetworkCredential]::new(
                    $smtpCredentials[0].UserName, [System.Guid]::NewGuid().ToString('N')
                )
            }

            $subject = 'Rejected-{0}' -f [System.Guid]::NewGuid()
            $status = $null

            try
            {
                $client.Send('sender@example.invalid', 'recipient@example.invalid', $subject, 'Negative control')
            }
            catch [System.Net.Mail.SmtpException]
            {
                $status = [System.Int32] $_.Exception.StatusCode
            }
            finally
            {
                $client.Dispose()
            }

            # SmtpClient can report 535 at AUTH or 530 at MAIL after a failed AUTH.
            ($status -eq 530 -or ($WrongPassword -and $status -eq 535)) | Should-BeTrue
            $inbox = Invoke-RestMethod -Uri "$api/api/v1/messages" -TimeoutSec 5 -UseBasicParsing -ErrorAction 'Stop'
            ($inbox.messages.Subject -contains $subject) | Should-BeFalse
        }

        Context 'When <Scenario>' -ForEach $deliveryCases {
            BeforeAll {
                $deliveryAccount = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')
                $profileName = 'Profile_{0}' -f [System.Guid]::NewGuid().ToString('N')
                $initialPort = $smtpPort
                $deliveryCredential = $smtpCredentials[0]

                if ($ChangePort)
                {
                    $deliveryCredential = $smtpCredentials[1]
                    $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
                    try
                    {
                        $listener.Start()
                        $initialPort = $listener.LocalEndpoint.Port
                    }
                    finally
                    {
                        $listener.Stop()
                    }
                }

                $newAccount = @{
                    ServerObject   = $server
                    Name           = $deliveryAccount
                    EmailAddress   = 'sender@example.invalid'
                    MailServerName = '127.0.0.1'
                    TcpPort        = $initialPort
                    Authentication = 'Basic'
                    SmtpCredential = $deliveryCredential
                    Force          = $true
                    ErrorAction    = 'Stop'
                }

                New-SqlDscMailAccount @newAccount
                New-SqlDscMailProfile -ServerObject $server -Name $profileName -Force -ErrorAction 'Stop'
                $link = @{
                    ServerObject = $server
                    ProfileName  = $profileName
                    AccountName  = $deliveryAccount
                    ErrorAction  = 'Stop'
                }

                Add-SqlDscMailProfileAccount @link -SequenceNumber 1 -Force
            }

            It 'Should deliver the first message with the expected authenticated user' {
                if ($ChangePort)
                {
                    # Read a fresh SMO object. DatabaseMail.exe has never sent from this account.
                    $connection = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
                    $account = Get-SqlDscMailAccount -ServerObject $connection -Name $deliveryAccount -ErrorAction 'Stop'
                    ($account | Get-SqlDscMailServer -ErrorAction 'Stop').Port | Should-Be $initialPort
                    $account | Set-SqlDscMailServer -TcpPort $smtpPort -Force -ErrorAction 'Stop'
                }

                $subject = 'Delivery-{0}' -f [System.Guid]::NewGuid()
                $query = @"
EXEC dbo.sp_send_dbmail
    @profile_name = N'$profileName',
    @recipients = 'recipient@example.invalid',
    @subject = N'$subject',
    @body = N'Database Mail authentication test';
"@
                ($mailpitReady -and (& $testMailpitListeners)) |
                    Should-BeTrue -Because 'only the local Mailpit process may receive credentials' -ErrorAction 'Stop'

                $null = Invoke-SqlDscQuery -ServerObject $server -DatabaseName 'msdb' -Query $query -Force -ErrorAction 'Stop'

                $timer = [System.Diagnostics.Stopwatch]::StartNew()
                do
                {
                    $mailpit.HasExited | Should-BeFalse -Because 'Mailpit must run until the message arrives' -ErrorAction 'Stop'

                    $inbox = Invoke-RestMethod -Uri "$api/api/v1/messages" -TimeoutSec 5 -UseBasicParsing -ErrorAction 'Stop'
                    $received = @($inbox.messages | Where-Object -FilterScript { $_.Subject -ceq $subject })
                    if ($received.Count -gt 0)
                    {
                        break
                    }

                    Start-Sleep -Milliseconds 500
                } while ($timer.Elapsed.TotalSeconds -lt 90)

                $received.Count | Should-Be 1 -Because 'Mailpit must receive the unique message within 90 seconds'
                ($received[0].Username -ceq $deliveryCredential.UserName) | Should-BeTrue
            }

            AfterAll {
                $cleanupErrors = @()
                try
                {
                    if ($link -and (Get-SqlDscMailProfileAccount @link))
                    {
                        Remove-SqlDscMailProfileAccount @link -Force
                    }
                }
                catch
                {
                    $cleanupErrors += $_
                }

                try
                {
                    Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' |
                        Remove-SqlDscMailProfile -Force -ErrorAction 'Stop'
                }
                catch
                {
                    $cleanupErrors += $_
                }

                try
                {
                    Get-SqlDscMailAccount -ServerObject $server -Name $deliveryAccount -ErrorAction 'Stop' |
                        Remove-SqlDscMailAccount -Force -ErrorAction 'Stop'
                }
                catch
                {
                    $cleanupErrors += $_
                }

                if ($cleanupErrors.Count -gt 0)
                {
                    throw [System.AggregateException]::new([System.Exception[]] $cleanupErrors.Exception)
                }
            }
        }

        AfterAll {
            $cleanupErrors = @()
            try
            {
                if ($initialMailXps -eq 0)
                {
                    Set-SqlDscConfigurationOption @mailOption -Value 0 -Force
                }
            }
            catch
            {
                $cleanupErrors += $_
            }

            try
            {
                if ($mailpit -and -not $mailpit.HasExited)
                {
                    $mailpit.Kill()
                    if (-not $mailpit.WaitForExit(5000))
                    {
                        throw 'Mailpit did not stop within five seconds.'
                    }
                }
            }
            catch
            {
                $cleanupErrors += $_
            }
            finally
            {
                if ($mailpit)
                {
                    $mailpit.Dispose()
                }
            }

            try
            {
                $directoryId = [System.Guid]::Parse($env:SqlDscMailpitDirectoryId)
                if ($directory -and (Split-Path -Path $directory -Leaf) -eq "Mailpit-$directoryId" -and
                    (Split-Path -Path $directory -Parent) -eq $env:TEMP.TrimEnd('\', '/'))
                {
                    Remove-Item -LiteralPath $directory -Recurse -Force -ErrorAction 'Stop'
                }
            }
            catch
            {
                $cleanupErrors += $_
            }
            finally
            {
                $env:SqlDscMailpitDirectory = $null
                $env:SqlDscMailpitDirectoryId = $null
            }

            if ($cleanupErrors.Count -gt 0)
            {
                throw [System.AggregateException]::new([System.Exception[]] $cleanupErrors.Exception)
            }
        }
    }

    AfterAll {
        if ($accountName)
        {
            Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop' |
                Remove-SqlDscMailAccount -Force -ErrorAction 'Stop'
        }
    }
}
