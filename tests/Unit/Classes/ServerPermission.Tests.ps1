<#
    .SYNOPSIS
        Unit test for ServerPermission class.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ServerPermission' -Tag 'ServerPermission' {
    Context 'When instantiating the class' {
        It 'Should not throw an error' {
            $script:mockServerPermissionInstance = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                [ServerPermission]::new()
            }
        }

        It 'Should be of the correct type' {
            $script:mockServerPermissionInstance | Should-BeTruthy
            $script:mockServerPermissionInstance.GetType().Name | Should-Be 'ServerPermission'
        }
    }

    Context 'When setting an reading values' {
        It 'Should be able to set value in instance' {
            $script:mockServerPermissionInstance = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $serverPermissionInstance = [ServerPermission]::new()

                $serverPermissionInstance.State = 'Grant'
                $serverPermissionInstance.Permission = 'ViewServerState'

                return $serverPermissionInstance
            }
        }

        It 'Should be able read the values from instance' {
            $script:mockServerPermissionInstance.State | Should-Be 'Grant'
            $script:mockServerPermissionInstance.Permission | Should-Be 'ViewServerState'
        }
    }

    Context 'When setting server permission names' {
        It 'Should accept every name in the SqlServerPermission enum' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockPermissionNames = [System.Enum]::GetNames([SqlServerPermission])

                $mockResult = [ServerPermission] @{
                    State      = 'Grant'
                    Permission = $mockPermissionNames
                }

                Should-HaveType -Actual $mockResult.Permission -Expected ([System.String[]])
                Should-BeCollection -Actual $mockResult.Permission -Expected $mockPermissionNames -IgnoreOrder

                $mockValidation = $mockResult.GetType().GetProperty('Permission').GetCustomAttributes(
                    [System.Management.Automation.ValidateSetAttribute],
                    $false
                )
                Should-BeCollection -Actual $mockValidation.ValidValues -Expected $mockPermissionNames -IgnoreOrder
            }
        }

        It 'Should reject an unknown server permission name' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockPermission = [ServerPermission] @{ State = 'Grant' }

                $null = { $mockPermission.Permission = 'UnknownPermission' } |
                    Should-Throw -FullyQualifiedErrorId 'ExceptionWhenSetting' -AllowNonTerminatingError
            }
        }

        It 'Should reject an invalid permission state' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockPermission = [ServerPermission] @{ Permission = @('CreateLogin') }

                $null = { $mockPermission.State = 'Revoke' } |
                    Should-Throw -FullyQualifiedErrorId 'ExceptionWhenSetting' -AllowNonTerminatingError
            }
        }
    }

    Context 'When comparing two objects using method Equals()' {
        Context 'When both objects are equal' {
            Context 'When property Permission has a single value' {
                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $serverPermissionInstance1 = [ServerPermission]::new()

                        $serverPermissionInstance1.State = 'Grant'
                        $serverPermissionInstance1.Permission = 'ViewServerState'

                        $serverPermissionInstance2 = [ServerPermission]::new()

                        $serverPermissionInstance2.State = 'Grant'
                        $serverPermissionInstance2.Permission = 'ViewServerState'

                        $serverPermissionInstance1 -eq $serverPermissionInstance2 | Should-BeTrue
                    }
                }
            }

            Context 'When property Permission has a multiple values' {
                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $serverPermissionInstance1 = [ServerPermission]::new()

                        $serverPermissionInstance1.State = 'Grant'
                        $serverPermissionInstance1.Permission = @('ViewServerState', 'AlterAnyAvailabilityGroup')

                        $serverPermissionInstance2 = [ServerPermission]::new()

                        $serverPermissionInstance2.State = 'Grant'
                        $serverPermissionInstance2.Permission = @('ViewServerState', 'AlterAnyAvailabilityGroup')

                        $serverPermissionInstance1 -eq $serverPermissionInstance2 | Should-BeTrue
                    }
                }
            }
        }

        Context 'When object has different value for property State' {
            Context 'When comparing Deny with Grant' {
                It 'Should instantiate two objects' {
                    $script:mockServerPermissionInstance1 = InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $serverPermissionInstance = [ServerPermission]::new()

                        $serverPermissionInstance.State = 'Deny'
                        $serverPermissionInstance.Permission = 'ViewServerState'

                        return $serverPermissionInstance
                    }

                    $script:mockServerPermissionInstance2 = InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $serverPermissionInstance = [ServerPermission]::new()

                        $serverPermissionInstance.State = 'Grant'
                        $serverPermissionInstance.Permission = 'ViewServerState'

                        return $serverPermissionInstance
                    }
                }

                It 'Should return $false' {
                    $script:mockServerPermissionInstance1 -eq $script:mockServerPermissionInstance2 | Should-BeFalse
                }
            }

            Context 'When comparing Grant with GrantWithGrant' {
                It 'Should instantiate two objects' {
                    $script:mockServerPermissionInstance1 = InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $serverPermissionInstance = [ServerPermission]::new()

                        $serverPermissionInstance.State = 'Grant'
                        $serverPermissionInstance.Permission = 'ViewServerState'

                        return $serverPermissionInstance
                    }

                    $script:mockServerPermissionInstance2 = InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $serverPermissionInstance = [ServerPermission]::new()

                        $serverPermissionInstance.State = 'GrantWithGrant'
                        $serverPermissionInstance.Permission = 'ViewServerState'

                        return $serverPermissionInstance
                    }
                }

                It 'Should return $false' {
                    $script:mockServerPermissionInstance1 -eq $script:mockServerPermissionInstance2 | Should-BeFalse
                }
            }
        }

        Context 'When object has different value for property Permission' {
            It 'Should instantiate two objects' {
                $script:mockServerPermissionInstance1 = InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $serverPermissionInstance = [ServerPermission]::new()

                    $serverPermissionInstance.State = 'Grant'
                    $serverPermissionInstance.Permission = 'ViewServerState'

                    return $serverPermissionInstance
                }

                $script:mockServerPermissionInstance2 = InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $serverPermissionInstance = [ServerPermission]::new()

                    $serverPermissionInstance.State = 'Grant'
                    $serverPermissionInstance.Permission = 'AlterAnyAvailabilityGroup'

                    return $serverPermissionInstance
                }
            }

            It 'Should return $false' {
                $script:mockServerPermissionInstance1 -eq $script:mockServerPermissionInstance2 | Should-BeFalse
            }
        }
    }

    Context 'When calling method GetHashCode()' {
        Context 'When two objects are equal' {
            It 'Should return the same hash code' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $serverPermissionInstance1 = [ServerPermission]::new()
                    $serverPermissionInstance1.State = 'Grant'
                    $serverPermissionInstance1.Permission = @('ViewServerState', 'AlterAnyAvailabilityGroup')

                    $serverPermissionInstance2 = [ServerPermission]::new()
                    $serverPermissionInstance2.State = 'Grant'
                    $serverPermissionInstance2.Permission = @('AlterAnyAvailabilityGroup', 'ViewServerState')

                    $serverPermissionInstance1.GetHashCode() | Should-Be $serverPermissionInstance2.GetHashCode()
                }
            }
        }

        Context 'When two objects have different State' {
            It 'Should return different hash codes' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $serverPermissionInstance1 = [ServerPermission]::new()
                    $serverPermissionInstance1.State = 'Grant'
                    $serverPermissionInstance1.Permission = 'ViewServerState'

                    $serverPermissionInstance2 = [ServerPermission]::new()
                    $serverPermissionInstance2.State = 'Deny'
                    $serverPermissionInstance2.Permission = 'ViewServerState'

                    $serverPermissionInstance1.GetHashCode() | Should-NotBe $serverPermissionInstance2.GetHashCode()
                }
            }
        }

        Context 'When two objects have different Permission' {
            It 'Should return different hash codes' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $serverPermissionInstance1 = [ServerPermission]::new()
                    $serverPermissionInstance1.State = 'Grant'
                    $serverPermissionInstance1.Permission = 'ViewServerState'

                    $serverPermissionInstance2 = [ServerPermission]::new()
                    $serverPermissionInstance2.State = 'Grant'
                    $serverPermissionInstance2.Permission = 'AlterAnyAvailabilityGroup'

                    $serverPermissionInstance1.GetHashCode() | Should-NotBe $serverPermissionInstance2.GetHashCode()
                }
            }
        }
    }

    Context 'When comparing two objects using method CompareTo()' {
        Context 'When the instance is compared against an invalid object' {
            It 'Should return a value less than zero' {
                $mockServerPermissionInstance1 = InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    [ServerPermission] @{
                        State      = 'Grant'
                        Permission = 'ViewServerState'
                    }
                }

                $mockErrorMessage = InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:localizedData.InvalidTypeForCompare
                }

                $mockErrorMessage = $mockErrorMessage -f @(
                    $mockServerPermissionInstance1.GetType().FullName
                    'System.String'
                )

                $mockErrorMessage = [System.ArgumentException]::new($mockErrorMessage, 'Object').Message

                # Escape the brackets so Pester can evaluate the string correctly.
                $mockErrorMessage = $mockErrorMessage -replace '\[', '`['
                $mockErrorMessage = $mockErrorMessage -replace '\]', '`]'

                $null = { $mockServerPermissionInstance1.CompareTo('AnyValue') } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }

        Context 'When the instance precedes the object being compared' {
            BeforeDiscovery {
                $testCases = @(
                    @{
                        MockInstanceState = 'Grant'
                        MockObjectState   = 'GrantWithGrant'
                    }
                    @{
                        MockInstanceState = 'Grant'
                        MockObjectState   = 'Deny'
                    }
                    @{
                        MockInstanceState = 'GrantWithGrant'
                        MockObjectState   = 'Deny'
                    }
                )
            }

            Context 'When the instance has the state ''<MockInstanceState>'' and object has state ''<MockObjectState>''' -ForEach $testCases {
                It 'Should return a value less than zero' {
                    $mockServerPermissionInstance1 = InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        [ServerPermission] @{
                            State      = $MockInstanceState
                            Permission = 'ViewServerState'
                        }
                    }

                    $mockServerPermissionInstance2 = InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        [ServerPermission] @{
                            State      = $MockObjectState
                            Permission = 'ViewServerState'
                        }
                    }

                    $mockServerPermissionInstance1.CompareTo($mockServerPermissionInstance2) | Should-BeLessThan 0
                }
            }
        }

        Context 'When the instance follows the object being compared' {
            BeforeDiscovery {
                $testCases = @(
                    @{
                        MockInstanceState = 'Deny'
                        MockObjectState   = 'Grant'
                    }
                    @{
                        MockInstanceState = 'GrantWithGrant'
                        MockObjectState   = 'Grant'
                    }
                    @{
                        MockInstanceState = 'Deny'
                        MockObjectState   = 'GrantWithGrant'
                    }
                )
            }

            Context 'When the instance has the state ''<MockInstanceState>'' and object has state ''<MockObjectState>''' -ForEach $testCases {
                It 'Should return a value less than zero' {
                    $mockServerPermissionInstance1 = InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        [ServerPermission] @{
                            State      = $MockInstanceState
                            Permission = 'ViewServerState'
                        }
                    }

                    $mockServerPermissionInstance2 = InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        [ServerPermission] @{
                            State      = $MockObjectState
                            Permission = 'ViewServerState'
                        }
                    }

                    $mockServerPermissionInstance1.CompareTo($mockServerPermissionInstance2) | Should-BeGreaterThan 0
                }
            }

            Context 'When the instance is compared against an object that is $null' {
                It 'Should return a value less than zero' {
                    $mockServerPermissionInstance1 = InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        [ServerPermission] @{
                            State      = 'Grant'
                            Permission = 'ViewServerState'
                        }
                    }

                    $mockServerPermissionInstance1.CompareTo($null) | Should-BeGreaterThan 0
                }
            }
        }

        Context 'When the instance is in the same position as the object being compared' {
            BeforeDiscovery {
                $testCases = @(
                    @{
                        MockInstanceState = 'Grant'
                        MockObjectState   = 'Grant'
                    }
                    @{
                        MockInstanceState = 'GrantWithGrant'
                        MockObjectState   = 'GrantWithGrant'
                    }
                    @{
                        MockInstanceState = 'Deny'
                        MockObjectState   = 'Deny'
                    }
                )
            }

            Context 'When the instance has the state ''<MockInstanceState>'' and object has state ''<MockObjectState>''' -ForEach $testCases {
                It 'Should return a value less than zero' {
                    $mockServerPermissionInstance1 = InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        [ServerPermission] @{
                            State      = $MockInstanceState
                            Permission = 'ViewServerState'
                        }
                    }

                    $mockServerPermissionInstance2 = InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        [ServerPermission] @{
                            State      = $MockObjectState
                            Permission = 'ViewServerState'
                        }
                    }

                    $mockServerPermissionInstance1.CompareTo($mockServerPermissionInstance2) | Should-Be 0
                }
            }
        }

        Context 'When sorting the instances' {
            BeforeDiscovery {
                $testCases = @(
                    @{
                        MockState = @('Grant', 'GrantWithGrant', 'Deny')
                    }
                    @{
                        MockState = @('GrantWithGrant', 'Grant', 'Deny')
                    }
                    @{
                        MockState = @('GrantWithGrant', 'Deny', 'Grant')
                    }
                    @{
                        MockState = @('Deny', 'GrantWithGrant', 'Grant')
                    }
                    @{
                        MockState = @('Grant', 'Deny', 'GrantWithGrant')
                    }
                    @{
                        MockState = @('Deny', 'Grant', 'GrantWithGrant')
                    }
                )
            }

            It 'Should always sort in the correct order' -ForEach $testCases {
                $mockServerPermissionArray = @(
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        foreach ($currentMockState in $MockState)
                        {
                            [ServerPermission] @{
                                State      = $currentMockState
                                Permission = 'ViewServerState'
                            }
                        }
                    }
                )

                $mockSortedArray = $mockServerPermissionArray | Sort-Object

                $mockSortedArray[0].State | Should-Be 'Grant'
                $mockSortedArray[1].State | Should-Be 'GrantWithGrant'
                $mockSortedArray[2].State | Should-Be 'Deny'
            }
        }
    }
}
