[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'New-SqlDscAgentOperator' -Tag 'Public' {
    Context 'When no settable property is specified' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer.JobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $operatorParameters = @{
                Name     = 'Sales'
                Force    = $true
                PassThru = $true
                Refresh  = $true
            }

            Mock -CommandName Get-AgentOperatorObject
        }

        It 'Should reject the pipeline before looking up or creating an operator' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                @($mockServer, $mockServer) | New-SqlDscAgentOperator @operatorParameters
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].FullyQualifiedErrorId | Should-Be 'Parameters,New-SqlDscAgentOperator'
            $result.Errors[0].Exception.Message | Should-BeLikeString '*(DRC0052)*'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeTrue
            Should-NotInvoke -CommandName Get-AgentOperatorObject
            $mockServer.JobServer.MockOperatorMethodCreateCalled | Should-Be 0
        }

        It 'Should let a typed catch handle the invalid arguments with ErrorAction Stop' {
            $operatorError = $null
            $operatorOutput = [System.Collections.Generic.List[object]]::new()
            $callerContinued = $false

            try
            {
                @($mockServer, $mockServer) | New-SqlDscAgentOperator @operatorParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $operatorOutput.Add($_) }
                $callerContinued = $true
            }
            catch [System.ArgumentException]
            {
                $operatorError = $_
            }

            $operatorError.FullyQualifiedErrorId | Should-Be 'Parameters,New-SqlDscAgentOperator'
            $operatorError.Exception.Message | Should-BeLikeString '*(DRC0052)*'
            $operatorOutput.Count | Should-Be 0
            $callerContinued | Should-BeFalse
            Should-NotInvoke -CommandName Get-AgentOperatorObject
            $mockServer.JobServer.MockOperatorMethodCreateCalled | Should-Be 0
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-ServerObject] <Server> [-Name] <string> [[-EmailAddress] <string>] [[-CategoryName] <string>] [[-NetSendAddress] <string>] [[-PagerAddress] <string>] [[-PagerDays] <WeekDays>] [[-SaturdayPagerEndTime] <timespan>] [[-SaturdayPagerStartTime] <timespan>] [[-SundayPagerEndTime] <timespan>] [[-SundayPagerStartTime] <timespan>] [[-WeekdayPagerEndTime] <timespan>] [[-WeekdayPagerStartTime] <timespan>] [-PassThru] [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'New-SqlDscAgentOperator').ParameterSets |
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
            $parameterInfo = (Get-Command -Name 'New-SqlDscAgentOperator').Parameters['ServerObject']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have ServerObject accept pipeline input' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscAgentOperator').Parameters['ServerObject']
            $parameterInfo.Attributes.ValueFromPipeline | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscAgentOperator').Parameters['Name']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }
    }

    Context 'When creating a new operator successfully' {
        BeforeAll {
            # Mock empty operator collection
            $script:mockOperatorCollection = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Operators = $script:mockOperatorCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
            $script:mockServerObject.InstanceName = 'TestInstance'

            # Mock Get-SqlDscAgentOperator to return null (operator doesn't exist)
            Mock -CommandName 'Get-SqlDscAgentOperator' -MockWith {
                return $null
            }
        }

        It 'Should call Create once for a new operator' {
            # Reset counter
            $script:mockJobServer.MockOperatorMethodCreateCalled = 0

            New-SqlDscAgentOperator -Force -ServerObject $script:mockServerObject -Name 'TestOperator' -EmailAddress 'test@contoso.com'

            $script:mockJobServer.MockOperatorMethodCreateCalled | Should-Be 1
        }

        It 'Should create an operator with the specified email address' {
            # Reset counter
            $script:mockJobServer.MockOperatorMethodCreateCalled = 0

            $null = New-SqlDscAgentOperator -Force -ServerObject $script:mockServerObject -Name 'TestOperator' -EmailAddress 'test@contoso.com'

            $script:mockJobServer.MockOperatorMethodCreateCalled | Should-Be 1
        }

        It 'Should return the operator with PassThru' {
            # Reset counter
            $script:mockJobServer.MockOperatorMethodCreateCalled = 0

            $result = New-SqlDscAgentOperator -Force -ServerObject $script:mockServerObject -Name 'TestOperator' -EmailAddress 'test@contoso.com' -PassThru

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestOperator'
            $script:mockJobServer.MockOperatorMethodCreateCalled | Should-Be 1
        }

        Context 'When using parameter WhatIf' {
            It 'Should skip creation with WhatIf' {
                # Reset counter
                $script:mockJobServer.MockOperatorMethodCreateCalled = 0

                $null = New-SqlDscAgentOperator -WhatIf -ServerObject $script:mockServerObject -Name 'TestOperator' -EmailAddress 'test@contoso.com'

                # Create method should not be called when using WhatIf
                $script:mockJobServer.MockOperatorMethodCreateCalled | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should create operator via pipeline without throwing an error' {
                # Reset counter
                $script:mockJobServer.MockOperatorMethodCreateCalled = 0

                $null = $script:mockServerObject | New-SqlDscAgentOperator -Force -Name 'TestOperator' -EmailAddress 'test@contoso.com'

                $script:mockJobServer.MockOperatorMethodCreateCalled | Should-Be 1
            }
        }

        Context 'When creating operator with different properties' {
            It 'Should create operator with property <PropertyName> set correctly' -ForEach @(
                @{
                    PropertyName = 'EmailAddress'
                    PropertyValue = 'test@contoso.com'
                    Parameters = @{ EmailAddress = 'test@contoso.com' }
                }
                @{
                    PropertyName = 'CategoryName'
                    PropertyValue = 'TestCategory'
                    Parameters = @{ CategoryName = 'TestCategory' }
                }
                @{
                    PropertyName = 'NetSendAddress'
                    PropertyValue = 'COMPUTER01'
                    Parameters = @{ NetSendAddress = 'COMPUTER01' }
                }
                @{
                    PropertyName = 'PagerAddress'
                    PropertyValue = '555-123-4567'
                    Parameters = @{ PagerAddress = '555-123-4567' }
                }
                @{
                    PropertyName = 'PagerDays'
                    PropertyValue = 'Weekdays'
                    Parameters = @{ PagerDays = 'Weekdays' }
                }
                @{
                    PropertyName = 'SaturdayPagerEndTime'
                    PropertyValue = [System.TimeSpan]::new(18, 0, 0)
                    Parameters = @{ SaturdayPagerEndTime = [System.TimeSpan]::new(18, 0, 0) }
                }
                @{
                    PropertyName = 'SaturdayPagerStartTime'
                    PropertyValue = [System.TimeSpan]::Zero
                    Parameters = @{ SaturdayPagerStartTime = [System.TimeSpan]::Zero }
                }
                @{
                    PropertyName = 'SundayPagerEndTime'
                    PropertyValue = [System.TimeSpan]::new(17, 0, 0)
                    Parameters = @{ SundayPagerEndTime = [System.TimeSpan]::new(17, 0, 0) }
                }
                @{
                    PropertyName = 'SundayPagerStartTime'
                    PropertyValue = [System.TimeSpan]::new(9, 0, 0)
                    Parameters = @{ SundayPagerStartTime = [System.TimeSpan]::new(9, 0, 0) }
                }
                @{
                    PropertyName = 'WeekdayPagerEndTime'
                    PropertyValue = [System.TimeSpan]::new(17, 30, 0)
                    Parameters = @{ WeekdayPagerEndTime = [System.TimeSpan]::new(17, 30, 0) }
                }
                @{
                    PropertyName = 'WeekdayPagerStartTime'
                    PropertyValue = [System.TimeSpan]::new(8, 30, 0)
                    Parameters = @{ WeekdayPagerStartTime = [System.TimeSpan]::new(8, 30, 0) }
                }
            ) {
                # Reset counter
                $script:mockJobServer.MockOperatorMethodCreateCalled = 0

                # Create parameters hash with base parameters
                $testParameters = @{
                    Force = $true
                    ServerObject = $script:mockServerObject
                    Name = "TestOperator_$PropertyName"
                    PassThru = $true
                }

                # Add the specific property being tested
                $testParameters += $Parameters

                $result = New-SqlDscAgentOperator @testParameters

                # Verify the operator was created
                $script:mockJobServer.MockOperatorMethodCreateCalled | Should-Be 1

                # Verify the property was set correctly
                $result.$PropertyName | Should-Be $PropertyValue
            }
        }

        Context 'When creating operator with multiple properties' {
            It 'Should create operator with all properties set correctly' {
                # Reset counter
                $script:mockJobServer.MockOperatorMethodCreateCalled = 0

                $testParameters = @{
                    Force = $true
                    ServerObject = $script:mockServerObject
                    Name = 'CompleteTestOperator'
                    EmailAddress = 'admin@contoso.com'
                    CategoryName = 'DatabaseAdmins'
                    NetSendAddress = 'SQLSERVER01'
                    PagerAddress = '555-999-8888'
                    PagerDays = 'EveryDay'
                    SaturdayPagerStartTime = [System.TimeSpan]::new(8, 0, 0)
                    SaturdayPagerEndTime = [System.TimeSpan]::new(18, 0, 0)
                    SundayPagerStartTime = [System.TimeSpan]::new(9, 0, 0)
                    SundayPagerEndTime = [System.TimeSpan]::new(17, 0, 0)
                    WeekdayPagerStartTime = [System.TimeSpan]::new(8, 0, 0)
                    WeekdayPagerEndTime = [System.TimeSpan]::new(17, 0, 0)
                    PassThru = $true
                }

                $result = New-SqlDscAgentOperator @testParameters

                # Verify the operator was created
                $script:mockJobServer.MockOperatorMethodCreateCalled | Should-Be 1

                # Verify all properties were set correctly
                $result.Name | Should-Be 'CompleteTestOperator'
                $result.EmailAddress | Should-Be 'admin@contoso.com'
                $result.CategoryName | Should-Be 'DatabaseAdmins'
                $result.NetSendAddress | Should-Be 'SQLSERVER01'
                $result.PagerAddress | Should-Be '555-999-8888'
                $result.PagerDays | Should-Be 'EveryDay'
                $result.SaturdayPagerStartTime | Should-Be ([System.TimeSpan]::new(8, 0, 0))
                $result.SaturdayPagerEndTime | Should-Be ([System.TimeSpan]::new(18, 0, 0))
                $result.SundayPagerStartTime | Should-Be ([System.TimeSpan]::new(9, 0, 0))
                $result.SundayPagerEndTime | Should-Be ([System.TimeSpan]::new(17, 0, 0))
                $result.WeekdayPagerStartTime | Should-Be ([System.TimeSpan]::new(8, 0, 0))
                $result.WeekdayPagerEndTime | Should-Be ([System.TimeSpan]::new(17, 0, 0))
            }
        }
    }

    Context 'When operator already exists' {
        BeforeAll {
            # Mock existing operator
            $script:mockExistingOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockExistingOperator.Name = 'ExistingOperator'

            # Mock operator collection with existing operator
            $script:mockOperatorCollection = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()
            $script:mockOperatorCollection.Add($script:mockExistingOperator)

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Operators = $script:mockOperatorCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
        }

        It 'Should report the existing operator and skip creation' {
            $expectedMessage = InModuleScope -ScriptBlock { $script:localizedData.New_SqlDscAgentOperator_OperatorAlreadyExists }

            $operatorError = {
                New-SqlDscAgentOperator -Force -ServerObject $script:mockServerObject -Name 'ExistingOperator' -EmailAddress 'test@contoso.com' -ErrorAction 'Stop'
            } | Should-Throw -ExceptionMessage ($expectedMessage -f 'ExistingOperator')

            $operatorError.FullyQualifiedErrorId | Should-Be 'NSAO0001,New-SqlDscAgentOperator'
            $operatorError.CategoryInfo.Category | Should-Be 'ResourceExists'
            $operatorError.TargetObject | Should-Be 'ExistingOperator'
            $script:mockJobServer.MockOperatorMethodCreateCalled | Should-Be 0
        }
    }

    Context 'When the operator lookup fails' {
        BeforeAll {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServerObject.JobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()

            Mock -CommandName Get-AgentOperatorObject -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }
        }

        It 'Should propagate the lookup error and skip creation' {
            $lookupError = {
                New-SqlDscAgentOperator -ServerObject $mockServerObject -Name 'TestOperator' -EmailAddress 'test@contoso.com' -Refresh -Force
            } | Should-Throw -ExceptionMessage 'Access denied'

            $lookupError.Exception | Should-HaveType ([System.UnauthorizedAccessException])
            $mockServerObject.JobServer.MockOperatorMethodCreateCalled | Should-Be 0
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq 'TestOperator' -and $Refresh
            }
        }
    }

    Context 'When create operation fails' {
        BeforeAll {
            # Mock empty operator collection
            $script:mockOperatorCollection = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Operators = $script:mockOperatorCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
            $script:mockServerObject.InstanceName = 'TestInstance'

            # Mock Get-SqlDscAgentOperator to return null (operator doesn't exist)
            Mock -CommandName 'Get-SqlDscAgentOperator' -MockWith {
                return $null
            }
        }

        It 'Should report the operator creation failure' {
            $expectedMessage = InModuleScope -ScriptBlock { $script:localizedData.New_SqlDscAgentOperator_CreateFailed }

            $null = { New-SqlDscAgentOperator -Force -ServerObject $script:mockServerObject -Name 'MockFailMethodCreateOperator' -EmailAddress 'test@contoso.com' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage ($expectedMessage -f 'MockFailMethodCreateOperator')
        }

        It 'Should count the failed call to Create' {
            # Reset counter
            $script:mockJobServer.MockOperatorMethodCreateCalled = 0

            $null = { New-SqlDscAgentOperator -Force -ServerObject $script:mockServerObject -Name 'MockFailMethodCreateOperator' -EmailAddress 'test@contoso.com' -ErrorAction 'Stop' } |
                Should-Throw

            # Counter should be incremented since Create() method was called, even though it failed
            $script:mockJobServer.MockOperatorMethodCreateCalled | Should-Be 1
        }
    }
}
