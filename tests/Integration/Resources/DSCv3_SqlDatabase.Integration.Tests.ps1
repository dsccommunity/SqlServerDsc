[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    <#
        Need to define that variables here to be used in the Pester Discover to
        build the ForEach-blocks.
    #>
    $script:dscResourceFriendlyName = 'SqlDatabase'
}

BeforeAll {
    Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
    $script:dscModuleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlDatabase'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag @('Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        # Output the PowerShell version used in the test
        Write-Verbose -Message "`nPowerShell version used in integration test:`n$($PSVersionTable | Out-String)" -Verbose

        $script:serverName = Get-ComputerName
        $script:instanceName = 'DSCSQLTEST'

        <#
            Credential object for DSCv3. Using lowercase 'username' and 'password'
            as required by DSCv3 psDscAdapter for PSCredential conversion.
            See PowerShell/DSC PR #1308 for details on credential handling in DSCv3.
        #>
        $script:sqlAdminCredential = @{
            username = '{0}\SqlAdmin' -f (Get-ComputerName)
            password = 'P@ssw0rd1'
        }
    }

    BeforeDiscovery {
        $traceLevels = @(
            @{ TraceLevel = 'debug' }
            @{ TraceLevel = 'trace' }
        )
    }

    Context 'When Microsoft DSC requests <TraceLevel> diagnostics' -ForEach $traceLevels {
        It 'Should return the model database and route the resource and command diagnostics' {
            $desired = @{
                InstanceName       = $script:instanceName
                ServerName         = $script:serverName
                Name               = 'model'
                CompatibilityLevel = 'Version160'
                Credential         = $script:sqlAdminCredential
            }

            # Keep the credential and the adapter trace out of the test output.
            $inputJson = $desired | ConvertTo-Json -Compress
            $output = $inputJson | dsc --trace-level $TraceLevel resource get --resource SqlServerDsc/SqlDatabase --output-format json --file - 2>&1
            $exitCode = $LASTEXITCODE
            $exitCode | Should-Be 0

            $json = $output | Where-Object -FilterScript { $_ -is [System.String] }
            $result = $json | ConvertFrom-Json -ErrorAction 'Stop'
            $result.actualState.Name | Should-Be 'model'
            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.Ensure | Should-Be 'Present'

            # The model database uses the default compatibility level of the CI instance.
            if ($env:TEST_CONFIGURATION -eq 'Integration_SQL2025')
            {
                $result.actualState.CompatibilityLevel | Should-Be 'Version170'
            }
            else
            {
                $result.actualState.CompatibilityLevel | Should-Be 'Version160'
            }

            # Match formatted messages. The trace also contains localization templates.
            $diagnostics = $output | Where-Object -FilterScript { $_ -is [System.Management.Automation.ErrorRecord] }
            $traceText = $diagnostics -join [System.Environment]::NewLine
            $traceText.Contains("Evaluating the current state of the database 'model' on the instance 'DSCSQLTEST'") | Should-BeTrue
            $traceText.Contains("Getting supported compatibility levels for instance 'DSCSQLTEST'") | Should-BeTrue
            $hasDebug = $traceText -match 'Found \d+ supported compatibility level\(s\) for SQL Server major version \d+'
            if ($TraceLevel -eq 'trace')
            {
                $hasDebug | Should-BeTrue
            }
            else
            {
                $hasDebug | Should-BeFalse
            }
        }
    }

    Context 'When getting the current state of the model database' {
        It 'Should return the expected current state for the model database' {
            $desiredParameters = @{
                InstanceName  = $script:instanceName
                ServerName    = $script:serverName
                Name          = 'model'
                RecoveryModel = 'Simple'
                Ensure        = 'Present'
                Credential    = $script:sqlAdminCredential
            }

            $result = $desiredParameters | ConvertTo-Json -Compress | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlDatabase --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, Name, Ensure, RecoveryModel
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.Name | Should-Be 'model'
            $result.actualState.InstanceName | Should-Be $script:instanceName
            $result.actualState.Ensure | Should-Be 'Present'
            @('Full', 'Simple', 'BulkLogged') | Should-ContainCollection ($result.actualState.RecoveryModel)
        }

        It 'Should return the expected current state for the master database' {
            $desiredParameters = @{
                InstanceName = $script:instanceName
                ServerName   = $script:serverName
                Name         = 'master'
                Ensure       = 'Present'
                Credential   = $script:sqlAdminCredential
            }

            $result = $desiredParameters | ConvertTo-Json -Compress | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlDatabase --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, Name, Ensure, RecoveryModel
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.Name | Should-Be 'master'
            $result.actualState.InstanceName | Should-Be $script:instanceName
            $result.actualState.Ensure | Should-Be 'Present'
        }
    }

    Context 'When testing the current state of the model database' {
        It 'Should return true when the database is in the desired state' {
            $desiredParameters = @{
                InstanceName = $script:instanceName
                ServerName   = $script:serverName
                Name         = 'model'
                Ensure       = 'Present'
                Credential   = $script:sqlAdminCredential
            }

            $result = $desiredParameters | ConvertTo-Json -Compress | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlDatabase --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeTrue
        }

        It 'Should return false when the database is not in the desired state' {
            # Request a non-existent database which should return Ensure = 'Absent'
            $desiredParameters = @{
                InstanceName = $script:instanceName
                ServerName   = $script:serverName
                Name         = 'NonExistentDatabase_DSCv3Test'
                Ensure       = 'Present'
                Credential   = $script:sqlAdminCredential
            }

            $result = $desiredParameters | ConvertTo-Json -Compress | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlDatabase --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeFalse
        }
    }

    Context 'When getting the current state of a non-existent database' {
        It 'Should return Ensure as Absent' {
            $desiredParameters = @{
                InstanceName = $script:instanceName
                ServerName   = $script:serverName
                Name         = 'NonExistentDatabase_DSCv3Test'
                Ensure       = 'Present'
                Credential   = $script:sqlAdminCredential
            }

            $result = $desiredParameters | ConvertTo-Json -Compress | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlDatabase --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, Name, Ensure, RecoveryModel
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.Name | Should-Be 'NonExistentDatabase_DSCv3Test'
            $result.actualState.Ensure | Should-Be 'Absent'
        }
    }

    Context 'When testing the model database with a different recovery model' {
        It 'Should return false when recovery model is not in desired state' {
            $desiredParameters = @{
                InstanceName  = $script:instanceName
                ServerName    = $script:serverName
                Name          = 'model'
                RecoveryModel = 'Simple'
                Ensure        = 'Present'
                Credential    = $script:sqlAdminCredential
            }

            $result = $desiredParameters | ConvertTo-Json -Compress | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlDatabase --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeFalse
        }
    }

    Context 'When setting the model database recovery model to Simple' {
        It 'Should successfully set the recovery model' {
            $desiredParameters = @{
                InstanceName  = $script:instanceName
                ServerName    = $script:serverName
                Name          = 'model'
                RecoveryModel = 'Simple'
                Ensure        = 'Present'
                Credential    = $script:sqlAdminCredential
            }

            $result = $desiredParameters | ConvertTo-Json -Compress | dsc --trace-level trace --trace-format json resource set --resource SqlServerDsc/SqlDatabase --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.afterState | Select-Object -Property InstanceName, Name, Ensure, RecoveryModel
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.afterState.RecoveryModel | Should-Be 'Simple'
        }
    }

    Context 'When testing the model database after setting recovery model to Simple' {
        It 'Should return true when recovery model is in desired state' {
            $desiredParameters = @{
                InstanceName  = $script:instanceName
                ServerName    = $script:serverName
                Name          = 'model'
                RecoveryModel = 'Simple'
                Ensure        = 'Present'
                Credential    = $script:sqlAdminCredential
            }

            $result = $desiredParameters | ConvertTo-Json -Compress | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlDatabase --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeTrue
        }
    }
}
