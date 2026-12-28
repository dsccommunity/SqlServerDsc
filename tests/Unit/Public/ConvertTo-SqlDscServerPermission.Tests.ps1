[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ConvertTo-SqlDscServerPermission' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'ConvertTo-SqlDscServerPermission').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'ConvertTo-SqlDscServerPermission'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerPermissionInfo] <ServerPermissionInfo[]> [<CommonParameters>]'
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

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'ConvertTo-SqlDscServerPermission'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('ServerPermissionInfo')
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

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'ConvertTo-SqlDscServerPermission').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('ServerPermission[]') -IgnoreOrder
    }

    Context 'When passing empty collection as PermissionInfo' {
        BeforeAll {
            [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()
        }

        It 'Should return the correct values' {
            $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

            $mockResult | Should-BeCollection -Count 0
        }

        Context 'When passing ServerPermissionInfo over the pipeline' {
            It 'Should return the correct values' {
                $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                $mockResult | Should-BeCollection -Count 0
            }
        }
    }

    Context 'When permission state is only Grant' {
        Context 'When the array contain a single PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet.ConnectSql = $true

                $mockServerPermissionInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo.PermissionState = 'Grant'
                $mockServerPermissionInfo.PermissionType = $mockServerPermissionSet

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Grant'
                $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
            }

            Context 'When passing ServerPermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Grant'
                    $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet1.ConnectSql = $true

                $mockServerPermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo1.PermissionState = 'Grant'
                $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                $mockServerPermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet2.AlterAnyAvailabilityGroup = $true

                $mockServerPermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo2.PermissionState = 'Grant'
                $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Grant'
                $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
            }

            Context 'When passing ServerPermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Grant'
                    $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                    $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a multiple permissions' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet1.ConnectSql = $true
                $mockServerPermissionSet1.ViewServerState = $true

                $mockServerPermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo1.PermissionState = 'Grant'
                $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                $mockServerPermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet2.AlterAnyAvailabilityGroup = $true
                $mockServerPermissionSet2.ControlServer = $true

                $mockServerPermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo2.PermissionState = 'Grant'
                $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Grant'
                $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                $mockResult[0].Permission | Should-ContainCollection 'ViewServerState'
                $mockResult[0].Permission | Should-ContainCollection 'ControlServer'
            }

            Context 'When passing ServerPermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Grant'
                    $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                    $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                    $mockResult[0].Permission | Should-ContainCollection 'ViewServerState'
                    $mockResult[0].Permission | Should-ContainCollection 'ControlServer'
                }
            }
        }
    }

    Context 'When permission state is only Deny' {
        Context 'When the array contain a single PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet.ConnectSql = $true

                $mockServerPermissionInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo.PermissionState = 'Deny'
                $mockServerPermissionInfo.PermissionType = $mockServerPermissionSet

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Deny'
                $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
            }

            Context 'When passing ServerPermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Deny'
                    $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet1.ConnectSql = $true

                $mockServerPermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo1.PermissionState = 'Deny'
                $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                $mockServerPermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet2.AlterAnyAvailabilityGroup = $true

                $mockServerPermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo2.PermissionState = 'Deny'
                $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Deny'
                $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
            }

            Context 'When passing ServerPermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Deny'
                    $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                    $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a multiple permissions' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet1.ConnectSql = $true
                $mockServerPermissionSet1.ViewServerState = $true

                $mockServerPermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo1.PermissionState = 'Deny'
                $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                $mockServerPermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet2.AlterAnyAvailabilityGroup = $true
                $mockServerPermissionSet2.ControlServer = $true

                $mockServerPermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo2.PermissionState = 'Deny'
                $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Deny'
                $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                $mockResult[0].Permission | Should-ContainCollection 'ViewServerState'
                $mockResult[0].Permission | Should-ContainCollection 'ControlServer'
            }

            Context 'When passing ServerPermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Deny'
                    $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                    $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                    $mockResult[0].Permission | Should-ContainCollection 'ViewServerState'
                    $mockResult[0].Permission | Should-ContainCollection 'ControlServer'
                }
            }
        }
    }

    Context 'When permission state is only GrantWithGrant' {
        Context 'When the array contain a single PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet.ConnectSql = $true

                $mockServerPermissionInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo.PermissionState = 'GrantWithGrant'
                $mockServerPermissionInfo.PermissionType = $mockServerPermissionSet

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'GrantWithGrant'
                $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
            }

            Context 'When passing ServerPermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'GrantWithGrant'
                    $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet1.ConnectSql = $true

                $mockServerPermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo1.PermissionState = 'GrantWithGrant'
                $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                $mockServerPermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet2.AlterAnyAvailabilityGroup = $true

                $mockServerPermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo2.PermissionState = 'GrantWithGrant'
                $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'GrantWithGrant'
                $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
            }

            Context 'When passing ServerPermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'GrantWithGrant'
                    $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                    $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a multiple permissions' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet1.ConnectSql = $true
                $mockServerPermissionSet1.ViewServerState = $true

                $mockServerPermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo1.PermissionState = 'GrantWithGrant'
                $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                $mockServerPermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet2.AlterAnyAvailabilityGroup = $true
                $mockServerPermissionSet2.ControlServer = $true

                $mockServerPermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo2.PermissionState = 'GrantWithGrant'
                $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'GrantWithGrant'
                $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                $mockResult[0].Permission | Should-ContainCollection 'ViewServerState'
                $mockResult[0].Permission | Should-ContainCollection 'ControlServer'
            }

            Context 'When passing ServerPermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'GrantWithGrant'
                    $mockResult[0].Permission | Should-ContainCollection 'ConnectSql'
                    $mockResult[0].Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                    $mockResult[0].Permission | Should-ContainCollection 'ViewServerState'
                    $mockResult[0].Permission | Should-ContainCollection 'ControlServer'
                }
            }
        }
    }

    Context 'When permission state have all states Grant, GrantWithGrant, and Deny' {
        Context 'When the array contain multiple PermissionInfo with a multiple permissions' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet1.ConnectSql = $true
                $mockServerPermissionSet1.ViewServerState = $true

                $mockServerPermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo1.PermissionState = 'GrantWithGrant'
                $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                $mockServerPermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet2.AlterAnyAvailabilityGroup = $true
                $mockServerPermissionSet2.ControlServer = $true

                $mockServerPermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo2.PermissionState = 'Grant'
                $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo2

                $mockServerPermissionSet3 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockServerPermissionSet3.AlterAnyEndpoint = $true
                $mockServerPermissionSet3.CreateEndpoint = $true

                $mockServerPermissionInfo3 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockServerPermissionInfo3.PermissionState = 'Deny'
                $mockServerPermissionInfo3.PermissionType = $mockServerPermissionSet3

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo3
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $mockServerPermissionInfoCollection

                $mockResult | Should-BeCollection -Count 3

                $grantPermission = $mockResult.Where({ $_.State -eq 'Grant' })

                $grantPermission.State | Should-Be 'Grant'
                $grantPermission.Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                $grantPermission.Permission | Should-ContainCollection 'ControlServer'

                $grantWithGrantPermission = $mockResult.Where({ $_.State -eq 'GrantWithGrant' })

                $grantWithGrantPermission.State | Should-Be 'GrantWithGrant'
                $grantWithGrantPermission.Permission | Should-ContainCollection 'ConnectSql'
                $grantWithGrantPermission.Permission | Should-ContainCollection 'ViewServerState'


                $denyPermission = $mockResult.Where({ $_.State -eq 'Deny' })

                $denyPermission.State | Should-Be 'Deny'
                $denyPermission.Permission | Should-ContainCollection 'AlterAnyEndpoint'
                $denyPermission.Permission | Should-ContainCollection 'CreateEndpoint'
            }

            Context 'When passing ServerPermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockServerPermissionInfoCollection | ConvertTo-SqlDscServerPermission

                    $mockResult | Should-BeCollection -Count 3

                    $grantPermission = $mockResult.Where({ $_.State -eq 'Grant' })

                    $grantPermission.State | Should-Be 'Grant'
                    $grantPermission.Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
                    $grantPermission.Permission | Should-ContainCollection 'ControlServer'

                    $grantWithGrantPermission = $mockResult.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantPermission.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantPermission.Permission | Should-ContainCollection 'ConnectSql'
                    $grantWithGrantPermission.Permission | Should-ContainCollection 'ViewServerState'


                    $denyPermission = $mockResult.Where({ $_.State -eq 'Deny' })

                    $denyPermission.State | Should-Be 'Deny'
                    $denyPermission.Permission | Should-ContainCollection 'AlterAnyEndpoint'
                    $denyPermission.Permission | Should-ContainCollection 'CreateEndpoint'
                }
            }
        }
    }
}
