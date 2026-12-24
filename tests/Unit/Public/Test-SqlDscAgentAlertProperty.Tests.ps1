[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscAgentAlertProperty' -Tag 'Public' {
    Context 'When Get-AgentAlertObject fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-AgentAlertObject -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should report the lookup failure and return false' {
            $result = Test-SqlDscAgentAlertProperty -ServerObject $mockServer -Name 'Sales' -Severity 16 -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors

            $result | Should-BeFalse
            $lookupErrors[-1].Exception.Message | Should-Be 'Lookup failed'
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Test-SqlDscAgentAlertProperty').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-SqlDscAgentAlertProperty'
                MockParameterSetName   = 'ByServerAndName'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Severity <int>] [-MessageId <int>] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Test-SqlDscAgentAlertProperty'
                MockParameterSetName   = 'ByAlertObject'
                MockExpectedParameters = '-AlertObject <Alert> [-Severity <int>] [-MessageId <int>] [<CommonParameters>]'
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

        It 'Should use ByServerAndName as the default parameter set' {
            (Get-Command -Name 'Test-SqlDscAgentAlertProperty').DefaultParameterSet | Should-Be 'ByServerAndName'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Test-SqlDscAgentAlertProperty'
                MockParameterSetName           = 'ByServerAndName'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Test-SqlDscAgentAlertProperty'
                MockParameterSetName           = 'ByAlertObject'
                MockExpectedPipelineParameters = @('AlertObject')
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

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Test-SqlDscAgentAlertProperty'
                MockParameterName = 'Severity'
                MockMinimum       = 0
                MockMaximum       = 25
            }
            @{
                MockCommandName   = 'Test-SqlDscAgentAlertProperty'
                MockParameterName = 'MessageId'
                MockMinimum       = 0
                MockMaximum       = 2147483647
            }
        ) {
            $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $mockValidateRange.MinRange | Should-Be $MockMinimum
            $mockValidateRange.MaxRange | Should-Be $MockMaximum
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Test-SqlDscAgentAlertProperty').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
        }
    }

    BeforeDiscovery {
        $alertInputs = @(
            @{ InputDescription = 'alert name'; FindByName = $true }
            @{ InputDescription = 'alert object'; FindByName = $false }
        )

        $invalidComparisons = @(
            @{
                ComparisonDescription = 'neither comparison parameter'
                ComparisonParameters  = @{}
                ExpectedMessage       = '*(DRC0052)*'
            }
            @{
                ComparisonDescription = 'both comparison parameters'
                ComparisonParameters  = @{
                    Severity  = 16
                    MessageId = 50001
                }
                ExpectedMessage       = '*(DRC0010)*'
            }
        )
    }

    Context 'When validating comparisons for an <InputDescription>' -ForEach $alertInputs {
        BeforeEach {
            $mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $mockAlert.UserData = [System.Collections.Generic.List[System.String]]::new()

            Add-Member -InputObject $mockAlert -MemberType ScriptProperty -Name 'Severity' -Force -Value {
                $this.UserData.Add('Severity')
                16
            }
            Add-Member -InputObject $mockAlert -MemberType ScriptProperty -Name 'MessageId' -Force -Value {
                $this.UserData.Add('MessageId')
                50001
            }

            if ($FindByName)
            {
                $alertParameters = @{
                    ServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                    Name         = 'TestAlert'
                }
            }
            else
            {
                $alertParameters = @{ AlertObject = $mockAlert }
            }

            Mock -CommandName Get-AgentAlertObject -MockWith { return $mockAlert }
        }

        It 'Should report an error and return false with <ComparisonDescription>' -ForEach $invalidComparisons {
            $records = @(Test-SqlDscAgentAlertProperty @alertParameters @ComparisonParameters -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $result.Count | Should-Be 1
            $result[0] | Should-BeFalse
            $commandErrors.Count | Should-Be 1
            $errorRecord = $commandErrors[0]
            $errorRecord.FullyQualifiedErrorId | Should-Be 'Parameters,Test-SqlDscAgentAlertProperty'
            $errorRecord.Exception | Should-HaveType ([System.ArgumentException])
            $errorRecord.Exception.Message | Should-BeLikeString $ExpectedMessage
            Should-NotInvoke -CommandName Get-AgentAlertObject
            $mockAlert.UserData.Count | Should-Be 0
        }

        It 'Should throw with ErrorAction Stop and <ComparisonDescription>' -ForEach $invalidComparisons {
            $errorRecord = $null
            $output = [System.Collections.Generic.List[System.Object]]::new()

            try
            {
                Test-SqlDscAgentAlertProperty @alertParameters @ComparisonParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $output.Add($_) }
            }
            catch [System.ArgumentException]
            {
                $errorRecord = $_
            }

            $errorRecord.FullyQualifiedErrorId | Should-Be 'Parameters,Test-SqlDscAgentAlertProperty'
            $errorRecord.Exception.Message | Should-BeLikeString $ExpectedMessage
            $output.Count | Should-Be 0
            Should-NotInvoke -CommandName Get-AgentAlertObject
            $mockAlert.UserData.Count | Should-Be 0
        }
    }

    Context 'When testing alert with severity' {
        BeforeAll {
            # Mock the alert object with specific severity using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'
            $script:mockAlert.Severity = 16
            $script:mockAlert.MessageId = 0

            # Mock server object using SMO stub types
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

            Mock -CommandName Get-AgentAlertObject -MockWith { return $script:mockAlert }
        }

        It 'Should return one true result for a matching severity' {
            $result = @(
                Test-SqlDscAgentAlertProperty -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16
            )

            $result.Count | Should-Be 1
            $result[0] | Should-BeTrue
            Should-Invoke -CommandName Get-AgentAlertObject -Exactly -Times 1 -Scope It
        }

        It 'Should return one false result for a nonmatching zero severity' {
            $result = @(
                Test-SqlDscAgentAlertProperty -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 0
            )

            $result.Count | Should-Be 1
            $result[0] | Should-BeFalse
        }
    }

    Context 'When testing alert with message ID' {
        BeforeAll {
            # Mock the alert object with specific message ID using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'
            $script:mockAlert.Severity = 0
            $script:mockAlert.MessageId = 50001

            # Mock server object using SMO stub types
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

            Mock -CommandName Get-AgentAlertObject -MockWith { return $script:mockAlert }
        }

        It 'Should return one true result for a matching message ID' {
            $result = @(
                Test-SqlDscAgentAlertProperty -ServerObject $script:mockServerObject -Name 'TestAlert' -MessageId 50001
            )

            $result.Count | Should-Be 1
            $result[0] | Should-BeTrue
        }

        It 'Should return one false result for a nonmatching message ID' {
            $result = @(
                Test-SqlDscAgentAlertProperty -ServerObject $script:mockServerObject -Name 'TestAlert' -MessageId 50002
            )

            $result.Count | Should-Be 1
            $result[0] | Should-BeFalse
        }
    }

    Context 'When alert does not exist' {
        BeforeAll {
            # Mock server object using SMO stub types
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

            Mock -CommandName 'Assert-BoundParameter' -ModuleName $script:moduleName
            Mock -CommandName 'Get-AgentAlertObject' -ModuleName $script:moduleName
            Mock -CommandName 'Write-Error' -ModuleName $script:moduleName
        }

        It 'Should return false when alert does not exist (with Severity)' {
            $result = Test-SqlDscAgentAlertProperty -ServerObject $script:mockServerObject -Name 'NonExistentAlert' -Severity 16

            $result | Should-BeFalse
            Should-Invoke -CommandName 'Get-AgentAlertObject' -Exactly -ModuleName $script:moduleName -Times 1
            Should-Invoke -CommandName 'Write-Error' -Exactly -ModuleName $script:moduleName -Times 1
        }

        It 'Should return false when alert does not exist (with MessageId)' {
            $result = Test-SqlDscAgentAlertProperty -ServerObject $script:mockServerObject -Name 'NonExistentAlert' -MessageId 50001

            $result | Should-BeFalse
            Should-Invoke -CommandName 'Get-AgentAlertObject' -Exactly -ModuleName $script:moduleName -Times 1
            Should-Invoke -CommandName 'Write-Error' -Exactly -ModuleName $script:moduleName -Times 1
        }

        It 'Should call Write-Error with correct parameters when alert does not exist' {
            $result = Test-SqlDscAgentAlertProperty -ServerObject $script:mockServerObject -Name 'NonExistentAlert' -Severity 16

            $result | Should-BeFalse
            Should-Invoke -CommandName 'Write-Error' -Exactly -ModuleName $script:moduleName -ParameterFilter {
                $Category -eq 'ObjectNotFound' -and $ErrorId -eq 'TSDAAP0001' -and $TargetObject -eq 'NonExistentAlert'
            } -Times 1
        }
    }

    Context 'When using AlertObject parameter set' {
        BeforeAll {
            # Mock the alert object using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'
            $script:mockAlert.Severity = 16
            $script:mockAlert.MessageId = 0

            Mock -CommandName 'Assert-BoundParameter' -ModuleName $script:moduleName
        }

        It 'Should return true when alert object has matching severity' {
            $result = $script:mockAlert | Test-SqlDscAgentAlertProperty -Severity 16

            $result | Should-BeTrue
            Should-Invoke -CommandName 'Assert-BoundParameter' -Exactly -ModuleName $script:moduleName -Times 2
        }

        It 'Should return false when alert object has non-matching severity' {
            $result = $script:mockAlert | Test-SqlDscAgentAlertProperty -Severity 14

            $result | Should-BeFalse
        }
    }

    Context 'When using pipeline input' {
        BeforeAll {
            # Mock the alert object using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'
            $script:mockAlert.Severity = 16

            # Mock the server object using SMO stub types
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

            Mock -CommandName 'Assert-BoundParameter' -ModuleName $script:moduleName
            Mock -CommandName 'Get-AgentAlertObject' -ModuleName $script:moduleName -MockWith { return $script:mockAlert }
        }

        It 'Should work with pipeline input' {
            $result = $script:mockServerObject | Test-SqlDscAgentAlertProperty -Name 'TestAlert' -Severity 16

            $result | Should-BeTrue
            Should-Invoke -CommandName 'Assert-BoundParameter' -Exactly -ModuleName $script:moduleName -Times 2
            Should-Invoke -CommandName 'Get-AgentAlertObject' -Exactly -ModuleName $script:moduleName -Times 1
        }
    }
}
