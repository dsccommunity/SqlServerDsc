<#
    .SYNOPSIS
        Unit test for DSC_SqlEndpointPermission DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlEndpointPermission'
    $moduleBase = (Get-Module -Name 'SqlServerDsc').ModuleBase
    $resourcePath = "$moduleBase/DSCResources/$dscResourceName/$dscResourceName.psm1"

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    $script:resourceModule = Import-Module -Name $resourcePath -PassThru -ErrorAction 'Stop'
    $ErrorActionPreference = $previousErrorActionPreference

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Mock:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $dscResourceName
}

Describe 'DSC_SqlEndpointPermission command metadata' {
    Context 'When checking Get-TargetResource metadata' -Tag 'Get' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Collections.Hashtable') -IgnoreOrder
            }
        }
    }

    Context 'When checking Test-TargetResource metadata' -Tag 'Test' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Test-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
            }
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'Permission'
                MockExpectedValues = @('CONNECT')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Test-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
            }
        }
    }

    Context 'When checking Set-TargetResource metadata' -Tag 'Set' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Set-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
            }
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'Permission'
                MockExpectedValues = @('CONNECT')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }
    }
}

Describe 'SqlEndpointPermission\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        $mockConnectSql = {
            return New-Object -TypeName Object |
                Add-Member -MemberType ScriptProperty -Name 'Endpoints' -Value {
                return @(
                    @{
                        # TypeName: Microsoft.SqlServer.Management.Smo.Endpoint
                        'DefaultEndpointMirror' = New-Object -TypeName Object |
                            Add-Member -MemberType NoteProperty -Name 'Name' -Value 'DefaultEndpointMirror' -PassThru |
                            Add-Member -MemberType ScriptMethod -Name 'EnumObjectPermissions' -Value {
                                param
                                (
                                    $permissionSet
                                )

                                return @(
                                    (
                                        New-Object -TypeName Object |
                                            Add-Member -MemberType NoteProperty -Name 'Grantee' -Value 'COMPANY\Account' -PassThru |
                                            Add-Member -MemberType NoteProperty -Name 'PermissionState' -Value 'Grant' -PassThru -Force
                                    )
                                )
                            } -PassThru -Force
                    }
                )
            } -PassThru -Force
        }

        Mock -CommandName Connect-SQL -MockWith $mockConnectSQL

        Mock -CommandName New-Object -MockWith {
            return [PSCustomObject]@{
                Connect = $true
            }
        } -ParameterFilter {
            $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ObjectPermissionSet'
        }

        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
                Name         = 'DefaultEndpointMirror'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the endpoint exist' {
            Context 'When the permission should be present' {
                It 'Should return the correct value for each property' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockGetTargetResourceParameters.Principal = 'COMPANY\Account'

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                        $result.Principal | Should-Be $mockGetTargetResourceParameters.Principal
                        $result.Permission | Should-Be 'CONNECT'
                    }
                }
            }

            Context 'When the permission should be absent' {
                It 'Should return the correct value for each property' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockGetTargetResourceParameters.Principal = 'COMPANY\MissingAccount'

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                        $result.Principal | Should-Be $mockGetTargetResourceParameters.Principal
                        $result.Permission | Should-BeFalsy
                    }
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the endpoint does not exist' {
            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockGetTargetResourceParameters.Name = 'MissingEndpoint'
                    $mockGetTargetResourceParameters.Principal = 'COMPANY\MissingAccount'

                    <#
                        This will throw an exception because the endpoint does not exist,
                        but that will also throw the outer exception in Get-TargetResource.
                    #>
                    $mockErrorMessage = '{0}*{1}' -f @(
                        ($script:localizedData.UnexpectedErrorFromGet -f 'MissingEndpoint'),
                        ($script:localizedData.EndpointNotFound -f 'MissingEndpoint')
                    )

                    $null = { Get-TargetResource @mockGetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')
                }
            }
        }
    }
}

Describe 'SqlEndpointPermission\Test-TargetResource' -Tag 'Test' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
                Name         = 'DefaultEndpointMirror'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTestTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the endpoint should exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        Ensure       = 'Present'
                        Name         = 'DefaultEndpointMirror'
                        Principal    = 'COMPANY\Account'
                        Permission   = 'CONNECT'
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.Principal = 'COMPANY\Account'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }

        Context 'When the endpoint should not exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        Ensure       = 'Absent'
                        Name         = 'DefaultEndpointMirror'
                        Principal    = 'COMPANY\Account'
                        Permission   = 'CONNECT'
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.Ensure = 'Absent'
                    $mockTestTargetResourceParameters.Principal = 'COMPANY\Account'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the endpoint exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        Ensure       = 'Absent'
                        Name         = 'DefaultEndpointMirror'
                        Principal    = 'COMPANY\MissingAccount'
                        Permission   = ''
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.Principal = 'COMPANY\MissingAccount'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }
        }
    }
}

Describe 'SqlEndpointPermission\Set-TargetResource' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
                Name         = 'DefaultEndpointMirror'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockSetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the permission should be present' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                    }
                }
            }

            It 'Should return the correct value for each property' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.Principal = 'COMPANY\Account'

                    $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When the permission should be absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                    }
                }
            }

            It 'Should return the correct value for each property' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.Ensure = 'Absent'
                    $mockSetTargetResourceParameters.Principal = 'COMPANY\MissingAccount'

                    $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            $mockConnectSql = {
                return New-Object -TypeName Object |
                    Add-Member -MemberType ScriptProperty -Name 'Endpoints' -Value {
                    return @(
                        @{
                            # TypeName: Microsoft.SqlServer.Management.Smo.Endpoint
                            'DefaultEndpointMirror' = New-Object -TypeName Object |
                                Add-Member -MemberType NoteProperty -Name 'Name' -Value 'DefaultEndpointMirror' -PassThru |
                                Add-Member -MemberType ScriptMethod -Name 'Grant' -Value {
                                    param
                                    (
                                        $permissionSet,
                                        $mockPrincipal
                                    )

                                    InModuleScope -ScriptBlock {
                                        $script:mockMethodGrantWasRun += 1
                                    }
                                } -PassThru |
                                Add-Member -MemberType ScriptMethod -Name 'Revoke' -Value {
                                    param
                                    (
                                        $permissionSet,
                                        $mockPrincipal
                                    )

                                    InModuleScope -ScriptBlock {
                                        $script:mockMethodRevokeWasRun += 1
                                    }
                                } -PassThru -Force
                        }
                    )
                } -PassThru -Force
            }

            Mock -CommandName Connect-SQL -MockWith $mockConnectSQL

            Mock -CommandName New-Object -MockWith {
                return [PSCustomObject]@{
                    Connect = $true
                }
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ObjectPermissionSet'
            }
        }

        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockMethodGrantWasRun = 0
                $script:mockMethodRevokeWasRun = 0
            }
        }

        Context 'When the permission should be present' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                    }
                }
            }

            It 'Should return the correct value for each property' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.Principal = 'COMPANY\Account'

                    $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-Object -Exactly -Scope It -Times 1

                    $mockMethodGrantWasRun | Should-Be 1
                    $mockMethodRevokeWasRun | Should-Be 0
                }
            }
        }

        Context 'When the permission should be absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                    }
                }
            }

            It 'Should return the correct value for each property' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.Ensure = 'Absent'
                    $mockSetTargetResourceParameters.Principal = 'COMPANY\MissingAccount'

                    $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-Object -Exactly -Scope It -Times 1

                    $mockMethodRevokeWasRun | Should-Be 1
                    $mockMethodGrantWasRun | Should-Be 0
                }
            }
        }

        Context 'When the endpoint is missing' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                    }
                }
            }

            It 'Should return throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.Ensure = 'Absent'
                    $mockSetTargetResourceParameters.Name = 'MissingEndpoint'
                    $mockSetTargetResourceParameters.Principal = 'COMPANY\Account'

                    $mockErrorMessage = $script:localizedData.EndpointNotFound -f 'MissingEndpoint'

                    $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }
    }
}
