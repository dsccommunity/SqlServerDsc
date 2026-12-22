[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Assert-SqlDscLogin' -Tag 'Public' {
    Context 'When a login exists' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            Mock -CommandName 'Test-SqlDscIsLogin' -MockWith { return $true }
        }

        It 'Should accept an existing login' {
            Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin'
        }

        It 'Should call Test-SqlDscIsLogin with correct parameters' {
            Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin'

            Should-Invoke -CommandName 'Test-SqlDscIsLogin' -Exactly -ParameterFilter {
                $ServerObject.InstanceName -eq 'TestInstance' -and
                $Name -eq 'TestLogin'
            } -Times 1 -Scope It
        }

        It 'Should accept ServerObject from pipeline' {
            $mockServerObject | Assert-SqlDscLogin -Name 'TestLogin'
        }
    }

    Context 'When a login does not exist' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            Mock -CommandName 'Test-SqlDscIsLogin' -MockWith { return $false }
        }

        It 'Should report a missing login with the localized message' {
            $expectedMessage = InModuleScope -ScriptBlock { $script:localizedData.Assert_Login_LoginMissing }
            $expectedMessage = $expectedMessage -f 'NonExistentLogin', $mockServerObject.InstanceName

            $null = { Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistentLogin' } |
                Should-Throw -ExceptionMessage $expectedMessage
        }

        It 'Should throw an error with the correct error category' {
            $loginError = { Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistentLogin' } | Should-Throw

            $loginError.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $loginError.FullyQualifiedErrorId | Should-Be 'ASDL0001,Assert-SqlDscLogin'
            $loginError.TargetObject | Should-Be 'NonExistentLogin'
        }

        It 'Should include the principal name in the error message' {
            $loginError = { Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistentLogin' } | Should-Throw

            $loginError.Exception.Message | Should-MatchString 'NonExistentLogin'
        }

        It 'Should include the instance name in the error message' {
            $loginError = { Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistentLogin' } | Should-Throw

            $loginError.Exception.Message | Should-MatchString $mockServerObject.InstanceName
        }

        It 'Should call Test-SqlDscIsLogin with correct parameters' {
            $null = { Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistentLogin' } | Should-Throw

            Should-Invoke -CommandName 'Test-SqlDscIsLogin' -Exactly -ParameterFilter {
                $ServerObject.InstanceName -eq 'TestInstance' -and
                $Name -eq 'NonExistentLogin'
            } -Times 1 -Scope It
        }
    }

    Context 'When the login lookup fails' {
        BeforeAll {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()

            Mock -CommandName Test-SqlDscIsLogin -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }
        }

        It 'Should propagate the lookup error' {
            $lookupError = { Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin' } |
                Should-Throw -ExceptionMessage 'Access denied'

            $lookupError.Exception | Should-HaveType ([System.UnauthorizedAccessException])
            Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Times 1 -Scope It -ParameterFilter {
                $ErrorAction -eq 'Stop'
            }
        }
    }

    Context 'When validating parameters' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
        }

        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Assert-SqlDscLogin').Parameters['ServerObject']
            $parameterInfo.Attributes.Mandatory | Should-ContainCollection $true
        }

        It 'Should have Name as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Assert-SqlDscLogin').Parameters['Name']
            $parameterInfo.Attributes.Mandatory | Should-ContainCollection $true
        }

        It 'Should accept ServerObject from pipeline' {
            $parameterInfo = (Get-Command -Name 'Assert-SqlDscLogin').Parameters['ServerObject']
            $parameterInfo.Attributes.ValueFromPipeline | Should-ContainCollection $true
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockParameterSetName = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [-Name] <string> [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Assert-SqlDscLogin').ParameterSets |
                Where-Object -FilterScript {
                    $_.Name -eq $mockParameterSetName
                } |
                Select-Object -Property @(
                    @{
                        Name = 'ParameterSetName'
                        Expression = { $_.Name }
                    },
                    @{
                        Name = 'ParameterListAsString'
                        Expression = { $_.ToString() }
                    }
                )

            $result.ParameterSetName | Should-Be $MockParameterSetName
            $result.ParameterListAsString | Should-Be $MockExpectedParameters
        }
    }
}
