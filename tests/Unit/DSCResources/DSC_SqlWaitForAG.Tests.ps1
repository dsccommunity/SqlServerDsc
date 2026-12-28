<#
    .SYNOPSIS
        Unit test for DSC_SqlWaitForAG DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlWaitForAG'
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

Describe 'DSC_SqlWaitForAG command metadata' {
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
    }
}

Describe 'SqlWaitForAG\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            <#
                Function stub of Get-ClusterGroup (when the Failover Cluster
                powershell module available, e.g on Linux).

                Must scope the function to the script-scope otherwise the code
                being tests will not find the stub.
            #>
            function script:Get-ClusterGroup
            {
                param
                (
                    # Will contain the cluster group name so mock can bind filters on it.
                    [Parameter()]
                    [System.String]
                    $Name
                )

                throw '{0}: StubNotImplemented' -f $MyInvocation.MyCommand
            }
        }

        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
                Name = 'AGTest'
                RetryIntervalSec = 1
                RetryCount = 2
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            Mock -CommandName Get-ClusterGroup -MockWith {
                return New-Object -TypeName PSObject -Property @{
                    Name = $Name
                }
            }

            Mock -CommandName Connect-SQL -MockWith {
                $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                $mockServerObject.IsHadrEnabled = $true
                $mockServerObject.Name = $ServerName
                $mockServerObject.ServiceName = $InstanceName

                # Define the availability group object
                $mockAvailabilityGroupObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
                $mockAvailabilityGroupObject.Name = 'AGTest'

                # Add the availability group to the server object
                $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroupObject)

                return $mockServerObject
            }
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result.ServerName | Should-Be 'localhost'
                $result.InstanceName | Should-Be 'MSSQLSERVER'
                $result.Name | Should-Be 'AGTest'
                $result.RetryIntervalSec | Should-Be 1
                $result.RetryCount | Should-Be 2
            }

            Should-Invoke -CommandName Get-ClusterGroup -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return that the group exist' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result.GroupExist | Should-BeTrue
            }

            Should-Invoke -CommandName Get-ClusterGroup -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When there are no cluster group' {
            BeforeAll {
                Mock -CommandName Get-ClusterGroup -MockWith {
                    return $null
                }
            }

            It 'Should return the same values as passed as parameters' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.ServerName | Should-Be 'localhost'
                    $result.InstanceName | Should-Be 'MSSQLSERVER'
                    $result.Name | Should-Be 'AGTest'
                    $result.RetryIntervalSec | Should-Be 1
                    $result.RetryCount | Should-Be 2
                }

                Should-Invoke -CommandName Get-ClusterGroup -Exactly -Scope It -Times 1
            }

            It 'Should return that the group does not exist' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.GroupExist | Should-BeFalse

                    Should-Invoke -CommandName Get-ClusterGroup -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When high-availability and disaster recover (HADR) is not enabled' {
            BeforeAll {
                Mock -CommandName Get-ClusterGroup -MockWith {
                    return New-Object -TypeName PSObject -Property @{
                        Name = $Name
                    }
                }

                Mock -CommandName Connect-SQL -MockWith {
                    $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                    $mockServerObject.IsHadrEnabled = $false
                    $mockServerObject.Name = $ServerName
                    $mockServerObject.ServiceName = $InstanceName

                    # Define the availability group object
                    $mockAvailabilityGroupObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
                    $mockAvailabilityGroupObject.Name = 'AGTest'

                    # Add the availability group to the server object
                    $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroupObject)

                    return $mockServerObject
                }
            }

            It 'Should return the same values as passed as parameters' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.ServerName | Should-Be 'localhost'
                    $result.InstanceName | Should-Be 'MSSQLSERVER'
                    $result.Name | Should-Be 'AGTest'
                    $result.RetryIntervalSec | Should-Be 1
                    $result.RetryCount | Should-Be 2
                }

                Should-Invoke -CommandName Get-ClusterGroup -Exactly -Scope It -Times 1
            }

            It 'Should return that the group does not exist' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.GroupExist | Should-BeFalse
                }
            }
        }

        Context 'When high-availability and disaster recover (HADR) is enabled, but Availability Group does not exist' {
            BeforeAll {
                Mock -CommandName Get-ClusterGroup -MockWith {
                    return New-Object -TypeName PSObject -Property @{
                        Name = $Name
                    }
                }

                Mock -CommandName Connect-SQL -MockWith {
                    $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                    $mockServerObject.IsHadrEnabled = $true
                    $mockServerObject.Name = $ServerName
                    $mockServerObject.ServiceName = $InstanceName

                    # Define the availability group object
                    $mockAvailabilityGroupObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
                    $mockAvailabilityGroupObject.Name = 'OtherAG'

                    # Add the availability group to the server object
                    $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroupObject)

                    return $mockServerObject
                }
            }

            It 'Should return the same values as passed as parameters' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.ServerName | Should-Be 'localhost'
                    $result.InstanceName | Should-Be 'MSSQLSERVER'
                    $result.Name | Should-Be 'AGTest'
                    $result.RetryIntervalSec | Should-Be 1
                    $result.RetryCount | Should-Be 2
                }

                Should-Invoke -CommandName Get-ClusterGroup -Exactly -Scope It -Times 1
            }

            It 'Should return that the group does not exist' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.GroupExist | Should-BeFalse
                }
            }
        }
    }
}

Describe 'SqlWaitForAG\Test-TargetResource' -Tag 'Test' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
                Name = 'AGTest'
                RetryIntervalSec = 1
                RetryCount = 2
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTestTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    GroupExist = $true
                }
            }
        }

        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Test-TargetResource @mockTestTargetResourceParameters

                $result | Should-BeTrue
            }

            Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    GroupExist = $false
                }
            }
        }

        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Test-TargetResource @mockTestTargetResourceParameters

                $result | Should-BeFalse
            }

            Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
        }
    }
}

Describe 'SqlWaitForAG\Set-TargetResource' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
                Name = 'AGTest'
                RetryIntervalSec = 1
                RetryCount = 2
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockSetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When there is no need to wait for Availability Group to be available' {
            BeforeAll {
                Mock -CommandName Start-Sleep
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        GroupExist = $true
                    }
                }
            }

            It 'Should not throw and call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Start-Sleep -Exactly -Scope It -Times 1
            }
        }

        Context 'When waiting for the Availability Group to be available' {
            BeforeAll {
                $script:mockWaitForAvailabilityGroup = $true

                # Setting up the mock to exit the loop.
                Mock -CommandName Start-Sleep -MockWith {
                    $script:mockWaitForAvailabilityGroup = $false
                }

                # Setting up the mock to loop once.
                Mock -CommandName Get-TargetResource -MockWith {
                    if ($script:mockWaitForAvailabilityGroup)
                    {
                        $mockGroupExist = $false
                    }
                    else
                    {
                        $mockGroupExist = $true
                    }

                    return @{
                        GroupExist = $mockGroupExist
                    }
                }
            }

            It 'Should not throw and call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                # Looping twice so these mocks are called twice.
                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 2
                Should-Invoke -CommandName Start-Sleep -Exactly -Scope It -Times 2
            }
        }

        Context 'When the Availability Group is never available' {
            BeforeAll {
                Mock -CommandName Start-Sleep
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        GroupExist = $false
                    }
                }
            }

            It 'Should not throw and call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:localizedData.FailedMessage -f 'AGTest'

                    $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }

                # Looping twice so these mocks are called twice.
                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 2
                Should-Invoke -CommandName Start-Sleep -Exactly -Scope It -Times 2
            }
        }
    }
}
