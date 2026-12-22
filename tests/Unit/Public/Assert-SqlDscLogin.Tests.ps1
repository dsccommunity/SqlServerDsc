[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Assert-SqlDscLogin' -Tag 'Public' {
    Context 'When a login exists' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            Mock -CommandName 'Test-SqlDscIsLogin' -MockWith { return $true }
        }

        It 'Should not throw an error when the login exists' {
            Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin'
        }

        It 'Should call Test-SqlDscIsLogin with correct parameters' {
            Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin'

            Should-Invoke -CommandName 'Test-SqlDscIsLogin' -Exactly -ParameterFilter {
                $ServerObject.InstanceName -eq 'TestInstance' -and
                $Name -eq 'TestLogin'
            } -Times 1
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

        It 'Should throw a terminating error when the login does not exist' {
            $null = { Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistentLogin' } | Should-Throw -ExceptionMessage "*does not exist as a login*"
        }

        It 'Should throw an error with the correct error category' {
            try
            {
                Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistentLogin'
            }
            catch
            {
                $_.CategoryInfo.Category | Should-Be 'ObjectNotFound'
                $_.FullyQualifiedErrorId | Should-Be 'ASDL0001,Assert-SqlDscLogin'
            }
        }

        It 'Should include the principal name in the error message' {
            $null = { Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistentLogin' } | Should-Throw -ExceptionMessage "*NonExistentLogin*"
        }

        It 'Should include the instance name in the error message' {
            $null = { Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistentLogin' } | Should-Throw -ExceptionMessage "*TestInstance*"
        }

        It 'Should call Test-SqlDscIsLogin with correct parameters' {
            $null = { Assert-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistentLogin' } | Should-Throw

            Should-Invoke -CommandName 'Test-SqlDscIsLogin' -Exactly -ParameterFilter {
                $ServerObject.InstanceName -eq 'TestInstance' -and
                $Name -eq 'NonExistentLogin'
            } -Times 1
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
