[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscConfigurationOption' -Tag 'Public' {
    Context 'When configuration metadata is unavailable' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer | Add-Member -NotePropertyName Configuration -NotePropertyValue $null -Force
        }

        It 'Should report the failed refresh' {
            $null = { Get-SqlDscConfigurationOption -ServerObject $mockServer -Refresh } |
                Should-Throw -FullyQualifiedErrorId 'InvokeMethodOnNull,Get-SqlDscConfigurationOption'
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Get-SqlDscConfigurationOption').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscConfigurationOption'
            MockParameterSetName   = 'Metadata'
            MockExpectedParameters = '-ServerObject <Server> [-Name <string>] [-Refresh] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Get-SqlDscConfigurationOption'
            MockParameterSetName   = 'Raw'
            MockExpectedParameters = '-ServerObject <Server> [-Name <string>] [-Raw] [-Refresh] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should use Metadata as the default parameter set' {
        (Get-Command -Name 'Get-SqlDscConfigurationOption').DefaultParameterSet | Should-Be 'Metadata'
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'Get-SqlDscConfigurationOption'
            MockParameterSetName           = 'Metadata'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Get-SqlDscConfigurationOption'
            MockParameterSetName           = 'Raw'
            MockExpectedPipelineParameters = @('ServerObject')
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

        $mockPipelineParameters = @(
            $mockParameterSet.Parameters |
                Where-Object -FilterScript { $_.ValueFromPipeline } |
                Select-Object -ExpandProperty Name
        )

        Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
    }

    It 'Should declare the expected output types for parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName         = 'Get-SqlDscConfigurationOption'
            MockParameterSetName    = 'Metadata'
            MockExpectedOutputTypes = @('System.Management.Automation.PSObject[]')
        }
        @{
            MockCommandName         = 'Get-SqlDscConfigurationOption'
            MockParameterSetName    = 'Raw'
            MockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.ConfigProperty[]')
        }
    ) {
        $mockOutputTypes = @(
            (Get-Command -Name $MockCommandName).ScriptBlock.Attributes |
                Where-Object -FilterScript {
                    $_ -is [System.Management.Automation.OutputTypeAttribute] -and
                    $_.ParameterSetName -contains $MockParameterSetName
                } |
                ForEach-Object -Process { $_.Type.Name }
        )

        Should-BeCollection -Actual $mockOutputTypes -Expected $MockExpectedOutputTypes -IgnoreOrder
    }

    Context 'When the specified configuration option does not exist' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Configuration' -Value {
                    return @{
                        Properties = @()
                    }
                } -PassThru -Force

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Unknown Option Name'
            }
        }

        Context 'When specifying to throw on error' {
            BeforeAll {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.ConfigurationOption_Get_Missing
                }
            }

            It 'Should throw the correct error' {
                $null = { Get-SqlDscConfigurationOption @mockDefaultParameters -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage ($mockErrorMessage -f 'Unknown Option Name')
            }
        }

        Context 'When ignoring the error' {
            It 'Should not throw an exception and return $null' {
                Get-SqlDscConfigurationOption @mockDefaultParameters -ErrorAction 'SilentlyContinue' |
                    Should-BeFalsy
            }
        }
    }

    Context 'When getting a specific configuration option' {
        BeforeAll {
            $configOption1 = [Microsoft.SqlServer.Management.Smo.ConfigProperty]::CreateTypeInstance()
            $configOption1.DisplayName = 'blocked process threshold (s)'
            $configOption1.RunValue = 10
            $configOption1.ConfigValue = 10
            $configOption1.Minimum = 0
            $configOption1.Maximum = 86400
            $configOption1.IsDynamic = $true

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Configuration' -Value {
                    return [PSCustomObject]@{
                        Properties = @($configOption1)
                        Refresh = { }
                    }
                } -PassThru -Force
        }

        It 'Should return the correct metadata values by default' {
            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'blocked process threshold (s)'
            }

            $result = Get-SqlDscConfigurationOption @mockDefaultParameters

            $result | Should-HaveType 'PSCustomObject'
            $result.PSTypeNames[0] | Should-Be 'SqlDsc.ConfigurationOption'

            $result.Name | Should-Be 'blocked process threshold (s)'
            $result.RunValue | Should-Be 10
            $result.ConfigValue | Should-Be 10
            $result.Minimum | Should-Be 0
            $result.Maximum | Should-Be 86400
            $result.IsDynamic | Should-BeTrue
        }

        It 'Should return raw ConfigProperty when using -Raw switch' {
            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'blocked process threshold (s)'
                Raw = $true
            }

            $result = Get-SqlDscConfigurationOption @mockDefaultParameters

            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.ConfigProperty'
            $result.DisplayName | Should-Be 'blocked process threshold (s)'
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should return the correct metadata values' {
                $result = $mockServerObject | Get-SqlDscConfigurationOption -Name 'blocked process threshold (s)'

                $result | Should-HaveType 'PSCustomObject'
                $result.PSTypeNames[0] | Should-Be 'SqlDsc.ConfigurationOption'
                $result.Name | Should-Be 'blocked process threshold (s)'
            }

            It 'Should return raw ConfigProperty when using -Raw switch' {
                $result = $mockServerObject | Get-SqlDscConfigurationOption -Name 'blocked process threshold (s)' -Raw

                $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.ConfigProperty'
                $result.DisplayName | Should-Be 'blocked process threshold (s)'
            }
        }
    }

    Context 'When getting all available configuration options' {
        BeforeAll {
            $configOption1 = [Microsoft.SqlServer.Management.Smo.ConfigProperty]::CreateTypeInstance()
            $configOption1.DisplayName = 'blocked process threshold (s)'
            $configOption1.RunValue = 10
            $configOption1.ConfigValue = 10
            $configOption1.Minimum = 0
            $configOption1.Maximum = 86400
            $configOption1.IsDynamic = $true

            $configOption2 = [Microsoft.SqlServer.Management.Smo.ConfigProperty]::CreateTypeInstance()
            $configOption2.DisplayName = 'show advanced options'
            $configOption2.RunValue = 1
            $configOption2.ConfigValue = 1
            $configOption2.Minimum = 0
            $configOption2.Maximum = 1
            $configOption2.IsDynamic = $true

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Configuration' -Value {
                    $properties = @($configOption1, $configOption2)
                    return [PSCustomObject]@{
                        Properties = $properties
                        Refresh = { }
                    } | Add-Member -MemberType ScriptMethod -Name 'ForEach' -Value { param($script) & $script } -PassThru
                } -PassThru -Force
        }

        It 'Should return the correct metadata values by default' {
            $result = Get-SqlDscConfigurationOption -ServerObject $mockServerObject

            Should-HaveType -Actual $result -Expected 'Object[]'
            Should-HaveType -Actual $result[0] -Expected 'PSCustomObject'
            Should-HaveType -Actual $result[1] -Expected 'PSCustomObject'
            $result | Should-BeCollection -Count 2
            $result[0].PSTypeNames[0] | Should-Be 'SqlDsc.ConfigurationOption'

            $result.Name | Should-ContainCollection 'show advanced options'
            $result.Name | Should-ContainCollection 'blocked process threshold (s)'
        }

        It 'Should return raw ConfigProperty objects when using -Raw switch' {
            $result = Get-SqlDscConfigurationOption -ServerObject $mockServerObject -Raw

            Should-HaveType -Actual $result -Expected 'Object[]'
            $result[0] | Should-HaveType 'Microsoft.SqlServer.Management.Smo.ConfigProperty'
            $result[1] | Should-HaveType 'Microsoft.SqlServer.Management.Smo.ConfigProperty'
            $result | Should-BeCollection -Count 2
            $result.DisplayName | Should-ContainCollection 'show advanced options'
            $result.DisplayName | Should-ContainCollection 'blocked process threshold (s)'
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should return the correct metadata values' {
                $result = $mockServerObject | Get-SqlDscConfigurationOption

                Should-HaveType -Actual $result -Expected 'Object[]'
                $result | Should-BeCollection -Count 2
                Should-HaveType -Actual $result[0] -Expected 'PSCustomObject'
                Should-HaveType -Actual $result[1] -Expected 'PSCustomObject'
                $result[0].PSTypeNames[0] | Should-Be 'SqlDsc.ConfigurationOption'

                $result.Name | Should-ContainCollection 'show advanced options'
                $result.Name | Should-ContainCollection 'blocked process threshold (s)'
            }

            It 'Should return raw ConfigProperty objects when using -Raw switch' {
                $result = $mockServerObject | Get-SqlDscConfigurationOption -Raw

                $result | Should-HaveType 'object[]'
                $result | Should-BeCollection -Count 2
                Should-HaveType -Actual $result[0] -Expected 'Microsoft.SqlServer.Management.Smo.ConfigProperty'
                Should-HaveType -Actual $result[1] -Expected 'Microsoft.SqlServer.Management.Smo.ConfigProperty'
                $result.DisplayName | Should-ContainCollection 'show advanced options'
                $result.DisplayName | Should-ContainCollection 'blocked process threshold (s)'
            }
        }
    }

    Context 'When testing argument completers through PowerShell tab completion system' {
        BeforeAll {
            # Import module to ensure tab completion is registered
            # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
            # PowerShell class types to get new identities, breaking type comparisons.
            Import-Module -Name $script:moduleName -ErrorAction 'Stop'

            # Create mock server object for testing
            $script:mockServerForTabCompletion = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerForTabCompletion.Name = 'TestServer'

            # Create test configuration properties
            $mockConfigProperty1 = [Microsoft.SqlServer.Management.Smo.ConfigProperty]::CreateTypeInstance()
            $mockConfigProperty1.DisplayName = 'max server memory (MB)'
            $mockConfigProperty1.ConfigValue = 2048
            $mockConfigProperty1.RunValue = 2048
            $mockConfigProperty1.Minimum = 0
            $mockConfigProperty1.Maximum = 2147483647

            $mockConfigProperty2 = [Microsoft.SqlServer.Management.Smo.ConfigProperty]::CreateTypeInstance()
            $mockConfigProperty2.DisplayName = 'cost threshold for parallelism'
            $mockConfigProperty2.ConfigValue = 5
            $mockConfigProperty2.RunValue = 5
            $mockConfigProperty2.Minimum = 0
            $mockConfigProperty2.Maximum = 32767

            $mockConfigProperty3 = [Microsoft.SqlServer.Management.Smo.ConfigProperty]::CreateTypeInstance()
            $mockConfigProperty3.DisplayName = 'max degree of parallelism'
            $mockConfigProperty3.ConfigValue = 0
            $mockConfigProperty3.RunValue = 0
            $mockConfigProperty3.Minimum = 0
            $mockConfigProperty3.Maximum = 32767

            # Create configuration properties collection
            $mockConfigurationProperties = [Microsoft.SqlServer.Management.Smo.ConfigPropertyCollection]::CreateTypeInstance()
            $mockConfigurationProperties.Add($mockConfigProperty1)
            $mockConfigurationProperties.Add($mockConfigProperty2)
            $mockConfigurationProperties.Add($mockConfigProperty3)

            # Create configuration object
            $mockConfiguration = [Microsoft.SqlServer.Management.Smo.Configuration]::CreateTypeInstance()
            $mockConfiguration.Properties = $mockConfigurationProperties

            $script:mockServerForTabCompletion.Configuration = $mockConfiguration

            # Store the server object in a script variable that can be accessed by tab completion
            $global:TestServerObject = $script:mockServerForTabCompletion
        }

        AfterAll {
            # Clean up global variable
            if (Get-Variable -Name 'TestServerObject' -Scope Global -ErrorAction SilentlyContinue) {
                Remove-Variable -Name 'TestServerObject' -Scope Global -Force
            }

            # Clean up global variables created in error handling tests
            if (Get-Variable -Name 'BadTestServerObject' -Scope Global -ErrorAction SilentlyContinue)
            {
                Remove-Variable -Name 'BadTestServerObject' -Scope Global -Force
            }

            if (Get-Variable -Name 'InvalidTestServerObject' -Scope Global -ErrorAction SilentlyContinue)
            {
                Remove-Variable -Name 'InvalidTestServerObject' -Scope Global -Force
            }
        }

        It 'Should provide Name parameter completions through TabExpansion2' {
            # This actually exercises the argument completer code through PowerShell's tab completion system
            $inputScript = 'Get-SqlDscConfigurationOption -ServerObject $global:TestServerObject -Name max'
            $result = TabExpansion2 -inputScript $inputScript -cursorColumn $inputScript.Length

            $result | Should-BeTruthy
            $result.CompletionMatches | Should-BeTruthy

            # Should find configuration options containing "max"
            $maxMemoryMatch = $result.CompletionMatches | Where-Object {
                $_.CompletionText -eq "'max server memory (MB)'"
            }
            $maxMemoryMatch | Should-BeTruthy
            $maxMemoryMatch.ToolTip | Should-MatchString "Current: 2048"

            $maxDegreeMatch = $result.CompletionMatches | Where-Object {
                $_.CompletionText -eq "'max degree of parallelism'"
            }
            $maxDegreeMatch | Should-BeTruthy
            $maxDegreeMatch.ToolTip | Should-MatchString "Current: 0"
        }

        It 'Should handle partial Name completions through TabExpansion2' {
            $inputScript = 'Get-SqlDscConfigurationOption -ServerObject $global:TestServerObject -Name cost'
            $result = TabExpansion2 -inputScript $inputScript -cursorColumn $inputScript.Length

            $result.CompletionMatches | Should-BeCollection -Count 1
            $result.CompletionMatches[0].CompletionText | Should-Be "'cost threshold for parallelism'"
            $result.CompletionMatches[0].ToolTip | Should-MatchString "Current: 5"
        }

        It 'Should execute Name argument completer code when retrieving command metadata' {
            # This approach actually executes the argument completer code during command introspection
            $command = Get-Command -Name 'Get-SqlDscConfigurationOption'

            # Create a mock parameter set to trigger argument completer execution
            $parameterInfo = $command.Parameters['Name']
            $completerAttribute = $parameterInfo.Attributes | Where-Object { $_ -is [System.Management.Automation.ArgumentCompleterAttribute] }

            # This executes the completer in the module's context
            $completions = & $completerAttribute.ScriptBlock 'Get-SqlDscConfigurationOption' 'Name' 'max' $null @{
                ServerObject = $script:mockServerForTabCompletion
            }

            $completions | Should-BeTruthy
            $completions | Should-BeCollection -Count 2

            $completions[0].CompletionText | Should-Be "'max degree of parallelism'"
            $completions[1].CompletionText | Should-Be "'max server memory (MB)'"
        }

        It 'Should return sorted completions' {
            $command = Get-Command -Name 'Get-SqlDscConfigurationOption'
            $parameterInfo = $command.Parameters['Name']
            $completerAttribute = $parameterInfo.Attributes | Where-Object { $_ -is [System.Management.Automation.ArgumentCompleterAttribute] }

            $completions = & $completerAttribute.ScriptBlock 'Get-SqlDscConfigurationOption' 'Name' '' $null @{
                ServerObject = $script:mockServerForTabCompletion
            }

            $completions | Should-BeCollection -Count 3
            # Should be sorted alphabetically by DisplayName
            $completions[0].CompletionText | Should-Be "'cost threshold for parallelism'"
            $completions[1].CompletionText | Should-Be "'max degree of parallelism'"
            $completions[2].CompletionText | Should-Be "'max server memory (MB)'"
        }

        It 'Should provide detailed tooltip information' {
            $command = Get-Command -Name 'Get-SqlDscConfigurationOption'
            $parameterInfo = $command.Parameters['Name']
            $completerAttribute = $parameterInfo.Attributes | Where-Object { $_ -is [System.Management.Automation.ArgumentCompleterAttribute] }

            $completions = & $completerAttribute.ScriptBlock 'Get-SqlDscConfigurationOption' 'Name' 'max server' $null @{
                ServerObject = $script:mockServerForTabCompletion
            }

            $completions | Should-BeCollection -Count 1
            $completion = $completions[0]
            $completion.ToolTip | Should-MatchString "Current: 2048"
            $completion.ToolTip | Should-MatchString "Run: 2048"
            $completion.ToolTip | Should-MatchString "Range: 0-2147483647"
        }

        It 'Should handle wildcard patterns in completions' {
            $command = Get-Command -Name 'Get-SqlDscConfigurationOption'
            $parameterInfo = $command.Parameters['Name']
            $completerAttribute = $parameterInfo.Attributes | Where-Object { $_ -is [System.Management.Automation.ArgumentCompleterAttribute] }

            # Test with partial word that should match multiple options
            $completions = & $completerAttribute.ScriptBlock 'Get-SqlDscConfigurationOption' 'Name' 'parallel' $null @{
                ServerObject = $script:mockServerForTabCompletion
            }

            $completions | Should-BeCollection -Count 2
            $completions[0].CompletionText | Should-Be "'cost threshold for parallelism'"
            $completions[1].CompletionText | Should-Be "'max degree of parallelism'"
        }

        It 'Should handle tab completion errors gracefully' {
            # Create a server object that will cause an error
            $badServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $badServer.Name = 'BadServer'
            Add-Member -InputObject $badServer -MemberType ScriptProperty -Name 'Configuration' -Value {
                throw 'Connection failed'
            } -Force
            $global:BadTestServerObject = $badServer

            $inputScript = 'Get-SqlDscConfigurationOption -ServerObject $global:BadTestServerObject -Name test'
            $result = TabExpansion2 -inputScript $inputScript -cursorColumn $inputScript.Length

            <#
                Should not throw an error and should return empty from argument completer, but then
                TabExpansion2 itself returns some default completions (like filesystem paths).
            #>
            $result | Should-HaveType ([System.Management.Automation.CommandCompletion])
            $result.CompletionMatches.ListItemText | Should-Be 'tests'
        }

        It 'Should handle missing ServerObject in tab completion gracefully' {
            # Test tab completion without a ServerObject
            $inputScript = 'Get-SqlDscConfigurationOption -Name test'
            $result = TabExpansion2 -inputScript $inputScript -cursorColumn $inputScript.Length

            <#
                Should not throw an error and should return empty from argument completer, but then
                TabExpansion2 itself returns some default completions (like filesystem paths).
            #>
            $result | Should-HaveType ([System.Management.Automation.CommandCompletion])
            $result.CompletionMatches.ListItemText | Should-Be 'tests'
        }

        It 'Should handle invalid ServerObject type gracefully' {
            # Test with wrong type of object
            $invalidServer = 'Not a server object'
            $global:InvalidTestServerObject = $invalidServer

            $inputScript = 'Get-SqlDscConfigurationOption -ServerObject $global:InvalidTestServerObject -Name test'
            $result = TabExpansion2 -inputScript $inputScript -cursorColumn $inputScript.Length

            <#
                Should not throw an error and should return empty from argument completer, but then
                TabExpansion2 itself returns some default completions (like filesystem paths).
            #>
            $result | Should-HaveType ([System.Management.Automation.CommandCompletion])
            $result.CompletionMatches.ListItemText | Should-Be 'tests'
        }
    }
}
