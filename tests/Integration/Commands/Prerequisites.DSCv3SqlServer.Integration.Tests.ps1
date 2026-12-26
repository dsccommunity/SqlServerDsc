[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Prerequisites - DSC v3 SQL Server exports' -Tag @('Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
    }

    It 'Should connect to <InstanceName> and read SQL Server Agent mail settings with the CI credential' -ForEach @(
        @{
            InstanceName  = 'MSSQLSERVER'
            EngineService = 'MSSQLSERVER'
            AgentService  = 'SQLSERVERAGENT'
        }
        @{
            InstanceName  = 'DSCSQLTEST'
            EngineService = 'MSSQL$DSCSQLTEST'
            AgentService  = 'SQLAgent$DSCSQLTEST'
        }
    ) {
        # Installation stops the default engine and its dependent Agent to save memory.
        # An unfiltered export discovers both installed instances.
        foreach ($serviceName in @($EngineService, $AgentService))
        {
            $service = Get-Service -Name $serviceName -ErrorAction 'Stop'
            if ($service.Status -eq 'Stopped')
            {
                $service.Start()
            }

            $timer = [System.Diagnostics.Stopwatch]::StartNew()
            while ($service.Status -ne 'Running' -and $timer.Elapsed.TotalSeconds -lt 60)
            {
                Start-Sleep -Seconds 1
                $service.Refresh()
            }

            $service.Status | Should-Be 'Running' -Because "service $serviceName on $InstanceName must start within 60 seconds" -ErrorAction 'Stop'
        }

        # Service status can change to Running before SQL Server accepts connections or enables Agent XPs.
        $ready = $false
        $timer = [System.Diagnostics.Stopwatch]::StartNew()
        do
        {
            $server = $null
            try
            {
                $operation = 'connect to the database engine'
                $server = Connect-SqlDscDatabaseEngine -InstanceName $InstanceName -Credential $credential -StatementTimeout 5 -ErrorAction 'Stop'
                $operation = 'check Agent XPs'
                $agentXps = Get-SqlDscConfigurationOption -ServerObject $server -Name 'Agent XPs' -Refresh -ErrorAction 'Stop'
                $lastFailure = "Agent XPs RunValue was $($agentXps.RunValue)"

                if ($agentXps.RunValue -eq 1)
                {
                    $operation = 'read SQL Server Agent mail settings'
                    $null = Get-SqlDscAgentMail -ServerObject $server -ErrorAction 'Stop'
                    $ready = $true
                    break
                }
            }
            catch
            {
                $lastFailure = "Could not $operation ($($_.FullyQualifiedErrorId), $($_.Exception.GetBaseException().GetType().Name))"
            }
            finally
            {
                if ($server)
                {
                    Disconnect-SqlDscDatabaseEngine -ServerObject $server -Force -ErrorAction 'Stop'
                }
            }

            Start-Sleep -Seconds 2
        } while ($timer.Elapsed.TotalSeconds -lt 60)

        $ready | Should-BeTrue -Because "$InstanceName and $AgentService must be ready for export within 60 seconds. $lastFailure"
    }
}
