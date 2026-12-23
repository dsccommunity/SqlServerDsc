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
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ByServerAndName'
                ExpectedParameters = '-ServerObject <Server> -Name <string> [-Severity <int>] [-MessageId <int>] [<CommonParameters>]'
            },
            @{
                ExpectedParameterSetName = 'ByAlertObject'
                ExpectedParameters = '-AlertObject <Alert> [-Severity <int>] [-MessageId <int>] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Test-SqlDscAgentAlertProperty').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )
            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When command has correct parameter properties' {
        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscAgentAlertProperty').Parameters['ServerObject']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have ServerObject accept pipeline input' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscAgentAlertProperty').Parameters['ServerObject']
            $parameterInfo.Attributes.ValueFromPipeline | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a mandatory parameter in ByServerAndName parameter set' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscAgentAlertProperty').Parameters['Name']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have AlertObject as a mandatory parameter in ByAlertObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscAgentAlertProperty').Parameters['AlertObject']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have AlertObject accept pipeline input' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscAgentAlertProperty').Parameters['AlertObject']
            $parameterInfo.Attributes.ValueFromPipeline | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Severity as an optional parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscAgentAlertProperty').Parameters['Severity']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }

        It 'Should have MessageId as an optional parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscAgentAlertProperty').Parameters['MessageId']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }
    }

    Context 'When validating parameter ranges' {
        It 'Should accept valid Severity values (0-25)' {
            $command = Get-Command -Name 'Test-SqlDscAgentAlertProperty'
            $severityParam = $command.Parameters['Severity']
            $validateRangeAttribute = $severityParam.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $validateRangeAttribute.MinRange | Should-Be 0
            $validateRangeAttribute.MaxRange | Should-Be 25
        }

        It 'Should accept valid MessageId values (0-2147483647)' {
            $command = Get-Command -Name 'Test-SqlDscAgentAlertProperty'
            $messageIdParam = $command.Parameters['MessageId']
            $validateRangeAttribute = $messageIdParam.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $validateRangeAttribute.MinRange | Should-Be 0
            $validateRangeAttribute.MaxRange | Should-Be 2147483647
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
