[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlDatabaseMailProfile'
}

BeforeAll {
    $script:dscModuleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlDatabaseMailProfile'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag @('Integration_SQL2022', 'Integration_SQL2025') {
    BeforeDiscovery {
        $scenarios = @(
            @{
                Scenario          = 'Create'
                DesiredProperties = @{
                    Ensure         = 'Present'
                    Description    = 'Alerts'
                    PublicAccess   = 'Public'
                }
                ExpectedBefore    = @{
                    Ensure         = 'Absent'
                }
            }
            @{
                Scenario          = 'Update'
                DesiredProperties = @{
                    Ensure         = 'Present'
                    Description    = 'Operations'
                    PublicAccess   = 'Private'
                }
                ExpectedBefore    = @{
                    Ensure         = 'Present'
                }
            }
            @{
                Scenario          = 'Remove'
                DesiredProperties = @{
                    Ensure         = 'Absent'
                }
                ExpectedBefore    = @{
                    Ensure         = 'Present'
                }
            }
        )
    }

    BeforeAll {
        Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $profileName = 'Profile_{0}' -f [System.Guid]::NewGuid().ToString('N')
    }

    Context 'When DSC v3 applies <Scenario>' -ForEach $scenarios {
        BeforeAll {
            $desired = @{
                InstanceName = 'DSCSQLTEST'
                ServerName   = Get-ComputerName
                ProfileName  = $profileName
                Credential   = @{
                    username = 'SqlAdmin'
                    password = $credential.GetNetworkCredential().Password
                }
            } + $DesiredProperties

            $desiredJson = $desired | ConvertTo-Json -Compress
        }

        It 'Should return the initial state before <Scenario>' {
            $result = dsc --trace-level info resource get --resource SqlServerDsc/SqlDatabaseMailProfile --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, ProfileName, Ensure, Description, PublicAccess
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.ProfileName | Should-Be $profileName

            foreach ($property in $ExpectedBefore.Keys)
            {
                $result.actualState.$property | Should-Be $ExpectedBefore[$property]
            }
        }

        It 'Should detect drift before <Scenario>' {
            $result = dsc --trace-level info resource test --resource SqlServerDsc/SqlDatabaseMailProfile --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeFalse
        }

        It 'Should apply <Scenario> in one set operation' {
            $result = dsc --trace-level info resource set --resource SqlServerDsc/SqlDatabaseMailProfile --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.afterState | Select-Object -Property InstanceName, ProfileName, Ensure, Description, PublicAccess
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.afterState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.afterState.ProfileName | Should-Be $profileName

            foreach ($property in $DesiredProperties.Keys)
            {
                $result.afterState.$property | Should-Be $DesiredProperties[$property]
            }
        }

        It 'Should report compliance after <Scenario>' {
            $result = dsc --trace-level info resource test --resource SqlServerDsc/SqlDatabaseMailProfile --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeTrue
        }

        It 'Should return the desired settings after <Scenario>' {
            $result = dsc --trace-level info resource get --resource SqlServerDsc/SqlDatabaseMailProfile --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, ProfileName, Ensure, Description, PublicAccess
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.ProfileName | Should-Be $profileName

            foreach ($property in $DesiredProperties.Keys)
            {
                $result.actualState.$property | Should-Be $DesiredProperties[$property]
            }
        }
    }

    AfterAll {
        if ($profileName)
        {
            Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' |
                Remove-SqlDscMailProfile -Force -ErrorAction 'Stop'
        }
    }
}
