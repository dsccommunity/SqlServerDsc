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
    Context 'When getting the current state of the resource' {
        It 'Should return {InitialState} for {ObjectName}' {
            $desiredParameters = @{
                Name = '{ObjectName}'
            }

            $result = dsc --trace-level info resource get --resource ExampleModule/ExampleResource --output-format json --input ($desiredParameters | ConvertTo-Json -Compress) | ConvertFrom-Json

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "Result:`n$($result | ConvertTo-Json -Depth 5 | Out-String)" -Verbose

            $result.actualState.Name | Should-Be $desiredParameters.Name
            $result.actualState.State | Should-Be '{InitialState}'
        }
    }

    Context 'When testing the current state of the resource' {
        It 'Should report that {ObjectName} has yet to reach {DesiredState}' {
            $desiredParameters = @{
                Name  = '{ObjectName}'
                State = '{DesiredState}'
            }

            $result = dsc --trace-level info resource test --resource ExampleModule/ExampleResource --output-format json --input ($desiredParameters | ConvertTo-Json -Compress) | ConvertFrom-Json

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "Result:`n$($result | ConvertTo-Json -Depth 5 | Out-String)" -Verbose

            $result.inDesiredState | Should-BeFalse
        }
    }

    Context 'When setting the current state of the resource' {
        It 'Should change {ObjectName} to {DesiredState}' {
            $desiredParameters = @{
                Name  = '{ObjectName}'
                State = '{DesiredState}'
            }

            $result = dsc --trace-level info resource set --resource ExampleModule/ExampleResource --output-format json --input ($desiredParameters | ConvertTo-Json -Compress) | ConvertFrom-Json

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "Result:`n$($result | ConvertTo-Json -Depth 5 | Out-String)" -Verbose

            $result.afterState.Name | Should-Be $desiredParameters.Name
            $result.afterState.State | Should-Be $desiredParameters.State
        }
    }

    Context 'When testing the current state of the resource after set' {
        It 'Should report that {ObjectName} is in {DesiredState} after set' {
            $desiredParameters = @{
                Name  = '{ObjectName}'
                State = '{DesiredState}'
            }

            $result = dsc --trace-level info resource test --resource ExampleModule/ExampleResource --output-format json --input ($desiredParameters | ConvertTo-Json -Compress) | ConvertFrom-Json

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "Result:`n$($result | ConvertTo-Json -Depth 5 | Out-String)" -Verbose

            $result.inDesiredState | Should-BeTrue
        }
    }
}
