[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'ExampleResource'
}

BeforeAll {
    $script:dscModuleName = 'ExampleModule'
    $script:dscResourceFriendlyName = 'ExampleResource'
    $resourceName = "$script:dscModuleName/$script:dscResourceFriendlyName"
    $resourceParameters = @('--resource', $resourceName, '--output-format', 'json')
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
            }
            @{
                Scenario          = 'Update'
                DesiredProperties = @{
                    Mode = 'Automatic'
                }
                ExpectedBefore    = @{
                    Mode = 'Manual'
                }
            }
            @{
                Scenario          = 'Remove'
                DesiredProperties = @{
                    Ensure = 'Absent'
                }
                ExpectedBefore    = @{
                    Ensure = 'Present'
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
            $result = dsc --trace-level trace resource get @resourceParameters --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property Name, Ensure, Mode
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.Name | Should-Be $desired.Name

            if ($ExpectedBefore.ContainsKey('Ensure'))
            {
                $result.actualState.Ensure | Should-Be $ExpectedBefore.Ensure
            }

            if ($ExpectedBefore.ContainsKey('Mode'))
            {
                $result.actualState.Mode | Should-Be $ExpectedBefore.Mode
            }
        }

        It 'Should detect drift before <Scenario>' {
            $result = dsc --trace-level trace resource test @resourceParameters --input $desiredJson |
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
            $result = dsc --trace-level trace resource set @resourceParameters --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.afterState | Select-Object -Property Name, Ensure, Mode
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.afterState.Name | Should-Be $desired.Name

            if ($desired.ContainsKey('Ensure'))
            {
                $result.afterState.Ensure | Should-Be $desired.Ensure
            }

            if ($desired.ContainsKey('Mode'))
            {
                $result.afterState.Mode | Should-Be $desired.Mode
            }
        }

        # Keep these tests for resources that advertise export.
        if ($Scenario -eq 'Create')
        {
            It 'Should include the created item in the full export and accept its properties as desired state' {
                $outputJson = dsc --trace-level trace resource export @resourceParameters
                $dscExitCode = $LASTEXITCODE

                if ($dscExitCode -ne 0)
                {
                    throw ('DSC export failed with exit code {0}.' -f $dscExitCode)
                }

                Write-Verbose -Message ($outputJson -join [System.Environment]::NewLine) -Verbose
                $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
                $exported = @($document.resources | Where-Object -FilterScript {
                    $_.properties.Name -eq $desired.Name
                })

                $exported.Count | Should-Be 1
                $exported[0].type | Should-Be $resourceName
                $settings = $exported[0].properties
                $settings.Mode | Should-Be $desired.Mode

                foreach ($entry in $document.resources)
                {
                    # Check connection and authentication inputs separately from managed keys.
                    ($null -eq $entry.properties.Credential) | Should-BeTrue
                }

                $exportedJson = $settings | ConvertTo-Json -Depth 100 -Compress
                $testOutput = $exportedJson |
                    dsc --trace-level trace resource test @resourceParameters --file -
                $dscExitCode = $LASTEXITCODE

                if ($dscExitCode -ne 0)
                {
                    throw ('DSC test failed with exit code {0}.' -f $dscExitCode)
                }

                Write-Verbose -Message ($testOutput -join [System.Environment]::NewLine) -Verbose
                $result = $testOutput | ConvertFrom-Json -ErrorAction 'Stop'
                $result.inDesiredState | Should-BeTrue
            }

            It 'Should export only the selected item and accept its properties as desired state' {
                $filter = @{ name = $desired.Name } | ConvertTo-Json -Compress
                $outputJson = $filter |
                    dsc --trace-level trace resource export @resourceParameters --file -
                $dscExitCode = $LASTEXITCODE

                if ($dscExitCode -ne 0)
                {
                    throw ('DSC export failed with exit code {0}.' -f $dscExitCode)
                }

                Write-Verbose -Message ($outputJson -join [System.Environment]::NewLine) -Verbose
                $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
                $document.resources.Count | Should-Be 1
                $document.resources[0].type | Should-Be $resourceName
                $settings = $document.resources[0].properties
                $settings.Name | Should-Be $desired.Name
                $settings.Mode | Should-Be $desired.Mode
                ($null -eq $settings.Credential) | Should-BeTrue

                $exportedJson = $settings | ConvertTo-Json -Depth 100 -Compress
                $testOutput = $exportedJson |
                    dsc --trace-level trace resource test @resourceParameters --file -
                $dscExitCode = $LASTEXITCODE

                if ($dscExitCode -ne 0)
                {
                    throw ('DSC test failed with exit code {0}.' -f $dscExitCode)
                }

                Write-Verbose -Message ($testOutput -join [System.Environment]::NewLine) -Verbose
                $result = $testOutput | ConvertFrom-Json -ErrorAction 'Stop'
                $result.inDesiredState | Should-BeTrue
            }
        }

        It 'Should report compliance after <Scenario>' {
            $result = dsc --trace-level trace resource test @resourceParameters --input $desiredJson |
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
            $result = dsc --trace-level trace resource get @resourceParameters --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE # cSpell: ignore LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property Name, Ensure, Mode
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.Name | Should-Be $desired.Name

            if ($desired.ContainsKey('Ensure'))
            {
                $result.actualState.Ensure | Should-Be $desired.Ensure
            }

            if ($desired.ContainsKey('Mode'))
            {
                $result.actualState.Mode | Should-Be $desired.Mode
            }
        }
    }
}
