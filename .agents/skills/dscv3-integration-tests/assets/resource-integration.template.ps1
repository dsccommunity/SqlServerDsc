[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'ExampleResource'
}

BeforeAll {
    $script:dscModuleName = 'ExampleModule'
    $script:dscResourceFriendlyName = 'ExampleResource'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag @('{IntegrationTag}') {
    BeforeDiscovery {
        $scenarios = @(
            @{
                Scenario          = 'Create'
                DesiredProperties = @{
                    Ensure = 'Present'
                    Mode   = 'Manual'
                }
                ExpectedBefore    = @{
                    Ensure = 'Absent'
                }
                ExpectedAfter     = @{
                    Ensure = 'Present'
                    Mode   = 'Manual'
                }
            }
            @{
                Scenario          = 'Update'
                DesiredProperties = @{
                    Mode = 'Automatic'
                }
                ExpectedBefore    = @{
                    Ensure = 'Present'
                    Mode   = 'Manual'
                }
                ExpectedAfter     = @{
                    Ensure = 'Present'
                    Mode   = 'Automatic'
                }
            }
            @{
                Scenario          = 'Remove'
                DesiredProperties = @{
                    Ensure = 'Absent'
                }
                ExpectedBefore    = @{
                    Ensure = 'Present'
                    Mode   = 'Automatic'
                }
                ExpectedAfter     = @{
                    Ensure = 'Absent'
                }
            }
        )
    }

    Context 'When DSC v3 applies <Scenario>' -ForEach $scenarios {
        BeforeAll {
            $desired = @{
                Name = '{ObjectName}'
            } + $DesiredProperties

            $desiredJson = $desired | ConvertTo-Json -Compress
        }

        It 'Should return the expected state before <Scenario>' {
            $result = dsc --trace-level info resource get --resource ExampleModule/ExampleResource --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property Name, Ensure, Mode
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.Name | Should-Be $desired.Name
            $result.actualState.Ensure | Should-Be $ExpectedBefore.Ensure

            if ($ExpectedBefore.Ensure -eq 'Present')
            {
                $result.actualState.Mode | Should-Be $ExpectedBefore.Mode
            }
        }

        It 'Should detect drift before <Scenario>' {
            $result = dsc --trace-level info resource test --resource ExampleModule/ExampleResource --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeFalse
        }

        It 'Should apply <Scenario> in one set operation' {
            $result = dsc --trace-level info resource set --resource ExampleModule/ExampleResource --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.afterState | Select-Object -Property Name, Ensure, Mode
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.afterState.Name | Should-Be $desired.Name
            $result.afterState.Ensure | Should-Be $ExpectedAfter.Ensure
        }

        It 'Should report compliance after <Scenario>' {
            $result = dsc --trace-level info resource test --resource ExampleModule/ExampleResource --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeTrue
        }

        It 'Should return the expected state after <Scenario>' {
            $result = dsc --trace-level info resource get --resource ExampleModule/ExampleResource --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property Name, Ensure, Mode
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.Name | Should-Be $desired.Name
            $result.actualState.Ensure | Should-Be $ExpectedAfter.Ensure

            if ($ExpectedAfter.Ensure -eq 'Present')
            {
                $result.actualState.Mode | Should-Be $ExpectedAfter.Mode
            }
        }
    }
}
