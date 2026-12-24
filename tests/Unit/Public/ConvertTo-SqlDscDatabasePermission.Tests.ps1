[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ConvertTo-SqlDscDatabasePermission' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'ConvertTo-SqlDscDatabasePermission').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'ConvertTo-SqlDscDatabasePermission'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-DatabasePermissionInfo] <DatabasePermissionInfo[]> [<CommonParameters>]'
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
            MockCommandName                = 'ConvertTo-SqlDscDatabasePermission'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('DatabasePermissionInfo')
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
        $mockOutputTypes = @((Get-Command -Name 'ConvertTo-SqlDscDatabasePermission').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('DatabasePermission[]') -IgnoreOrder
    }

    Context 'When passing empty collection as PermissionInfo' {
        BeforeAll {
            [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()
        }

        It 'Should return the correct values' {
            $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

            $mockResult | Should-BeCollection -Count 0
        }

        Context 'When passing DatabasePermissionInfo over the pipeline' {
            It 'Should return the correct values' {
                $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                $mockResult | Should-BeCollection -Count 0
            }
        }
    }

    Context 'When permission state is only Grant' {
        Context 'When the array contain a single PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet.Connect = $true

                $mockDatabasePermissionInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo.PermissionState = 'Grant'
                $mockDatabasePermissionInfo.PermissionType = $mockDatabasePermissionSet

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Grant'
                $mockResult[0].Permission | Should-ContainCollection 'Connect'
            }

            Context 'When passing DatabasePermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Grant'
                    $mockResult[0].Permission | Should-ContainCollection 'Connect'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet1.Connect = $true

                $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo1.PermissionState = 'Grant'
                $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet2.Alter = $true

                $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo2.PermissionState = 'Grant'
                $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Grant'
                $mockResult[0].Permission | Should-ContainCollection 'Connect'
                $mockResult[0].Permission | Should-ContainCollection 'Alter'
            }

            Context 'When passing DatabasePermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Grant'
                    $mockResult[0].Permission | Should-ContainCollection 'Connect'
                    $mockResult[0].Permission | Should-ContainCollection 'Alter'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a multiple permissions' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet1.Connect = $true
                $mockDatabasePermissionSet1.Select = $true

                $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo1.PermissionState = 'Grant'
                $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet2.Alter = $true
                $mockDatabasePermissionSet2.Delete = $true

                $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo2.PermissionState = 'Grant'
                $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Grant'
                $mockResult[0].Permission | Should-ContainCollection 'Connect'
                $mockResult[0].Permission | Should-ContainCollection 'Alter'
                $mockResult[0].Permission | Should-ContainCollection 'Select'
                $mockResult[0].Permission | Should-ContainCollection 'Delete'
            }

            Context 'When passing DatabasePermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Grant'
                    $mockResult[0].Permission | Should-ContainCollection 'Connect'
                    $mockResult[0].Permission | Should-ContainCollection 'Alter'
                    $mockResult[0].Permission | Should-ContainCollection 'Select'
                    $mockResult[0].Permission | Should-ContainCollection 'Delete'
                }
            }
        }
    }

    Context 'When permission state is only Deny' {
        Context 'When the array contain a single PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet.Connect = $true

                $mockDatabasePermissionInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo.PermissionState = 'Deny'
                $mockDatabasePermissionInfo.PermissionType = $mockDatabasePermissionSet

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Deny'
                $mockResult[0].Permission | Should-ContainCollection 'Connect'
            }

            Context 'When passing DatabasePermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Deny'
                    $mockResult[0].Permission | Should-ContainCollection 'Connect'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet1.Connect = $true

                $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo1.PermissionState = 'Deny'
                $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet2.Alter = $true

                $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo2.PermissionState = 'Deny'
                $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Deny'
                $mockResult[0].Permission | Should-ContainCollection 'Connect'
                $mockResult[0].Permission | Should-ContainCollection 'Alter'
            }

            Context 'When passing DatabasePermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Deny'
                    $mockResult[0].Permission | Should-ContainCollection 'Connect'
                    $mockResult[0].Permission | Should-ContainCollection 'Alter'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a multiple permissions' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet1.Connect = $true
                $mockDatabasePermissionSet1.Select = $true

                $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo1.PermissionState = 'Deny'
                $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet2.Alter = $true
                $mockDatabasePermissionSet2.Delete = $true

                $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo2.PermissionState = 'Deny'
                $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'Deny'
                $mockResult[0].Permission | Should-ContainCollection 'Connect'
                $mockResult[0].Permission | Should-ContainCollection 'Alter'
                $mockResult[0].Permission | Should-ContainCollection 'Select'
                $mockResult[0].Permission | Should-ContainCollection 'Delete'
            }

            Context 'When passing DatabasePermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'Deny'
                    $mockResult[0].Permission | Should-ContainCollection 'Connect'
                    $mockResult[0].Permission | Should-ContainCollection 'Alter'
                    $mockResult[0].Permission | Should-ContainCollection 'Select'
                    $mockResult[0].Permission | Should-ContainCollection 'Delete'
                }
            }
        }
    }

    Context 'When permission state is only GrantWithGrant' {
        Context 'When the array contain a single PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet.Connect = $true

                $mockDatabasePermissionInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo.PermissionState = 'GrantWithGrant'
                $mockDatabasePermissionInfo.PermissionType = $mockDatabasePermissionSet

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'GrantWithGrant'
                $mockResult[0].Permission | Should-ContainCollection 'Connect'
            }

            Context 'When passing DatabasePermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'GrantWithGrant'
                    $mockResult[0].Permission | Should-ContainCollection 'Connect'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a single permission' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet1.Connect = $true

                $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo1.PermissionState = 'GrantWithGrant'
                $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet2.Alter = $true

                $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo2.PermissionState = 'GrantWithGrant'
                $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'GrantWithGrant'
                $mockResult[0].Permission | Should-ContainCollection 'Connect'
                $mockResult[0].Permission | Should-ContainCollection 'Alter'
            }

            Context 'When passing DatabasePermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'GrantWithGrant'
                    $mockResult[0].Permission | Should-ContainCollection 'Connect'
                    $mockResult[0].Permission | Should-ContainCollection 'Alter'
                }
            }
        }

        Context 'When the array contain multiple PermissionInfo with a multiple permissions' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet1.Connect = $true
                $mockDatabasePermissionSet1.Select = $true

                $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo1.PermissionState = 'GrantWithGrant'
                $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet2.Alter = $true
                $mockDatabasePermissionSet2.Delete = $true

                $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo2.PermissionState = 'GrantWithGrant'
                $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

                $mockResult | Should-BeCollection -Count 1

                $mockResult[0].State | Should-Be 'GrantWithGrant'
                $mockResult[0].Permission | Should-ContainCollection 'Connect'
                $mockResult[0].Permission | Should-ContainCollection 'Alter'
                $mockResult[0].Permission | Should-ContainCollection 'Select'
                $mockResult[0].Permission | Should-ContainCollection 'Delete'
            }

            Context 'When passing DatabasePermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                    $mockResult | Should-BeCollection -Count 1

                    $mockResult[0].State | Should-Be 'GrantWithGrant'
                    $mockResult[0].Permission | Should-ContainCollection 'Connect'
                    $mockResult[0].Permission | Should-ContainCollection 'Alter'
                    $mockResult[0].Permission | Should-ContainCollection 'Select'
                    $mockResult[0].Permission | Should-ContainCollection 'Delete'
                }
            }
        }
    }

    Context 'When permission state have all states Grant, GrantWithGrant, and Deny' {
        Context 'When the array contain multiple PermissionInfo with a multiple permissions' {
            BeforeAll {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet1.Connect = $true
                $mockDatabasePermissionSet1.Select = $true

                $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo1.PermissionState = 'GrantWithGrant'
                $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet2.Alter = $true
                $mockDatabasePermissionSet2.Delete = $true

                $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo2.PermissionState = 'Grant'
                $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2

                $mockDatabasePermissionSet3 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet3.Update = $true
                $mockDatabasePermissionSet3.Insert = $true

                $mockDatabasePermissionInfo3 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo3.PermissionState = 'Deny'
                $mockDatabasePermissionInfo3.PermissionType = $mockDatabasePermissionSet3

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo3
            }

            It 'Should return the correct values' {
                $mockResult = ConvertTo-SqlDscDatabasePermission -DatabasePermissionInfo $mockDatabasePermissionInfoCollection

                $mockResult | Should-BeCollection -Count 3

                $grantPermission = $mockResult.Where({ $_.State -eq 'Grant' })

                $grantPermission.State | Should-Be 'Grant'
                $grantPermission.Permission | Should-ContainCollection 'Alter'
                $grantPermission.Permission | Should-ContainCollection 'Delete'

                $grantWithGrantPermission = $mockResult.Where({ $_.State -eq 'GrantWithGrant' })

                $grantWithGrantPermission.State | Should-Be 'GrantWithGrant'
                $grantWithGrantPermission.Permission | Should-ContainCollection 'Connect'
                $grantWithGrantPermission.Permission | Should-ContainCollection 'Select'


                $denyPermission = $mockResult.Where({ $_.State -eq 'Deny' })

                $denyPermission.State | Should-Be 'Deny'
                $denyPermission.Permission | Should-ContainCollection 'Update'
                $denyPermission.Permission | Should-ContainCollection 'Insert'
            }

            Context 'When passing DatabasePermissionInfo over the pipeline' {
                It 'Should return the correct values' {
                    $mockResult = $mockDatabasePermissionInfoCollection | ConvertTo-SqlDscDatabasePermission

                    $mockResult | Should-BeCollection -Count 3

                    $grantPermission = $mockResult.Where({ $_.State -eq 'Grant' })

                    $grantPermission.State | Should-Be 'Grant'
                    $grantPermission.Permission | Should-ContainCollection 'Alter'
                    $grantPermission.Permission | Should-ContainCollection 'Delete'

                    $grantWithGrantPermission = $mockResult.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantPermission.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantPermission.Permission | Should-ContainCollection 'Connect'
                    $grantWithGrantPermission.Permission | Should-ContainCollection 'Select'


                    $denyPermission = $mockResult.Where({ $_.State -eq 'Deny' })

                    $denyPermission.State | Should-Be 'Deny'
                    $denyPermission.Permission | Should-ContainCollection 'Update'
                    $denyPermission.Permission | Should-ContainCollection 'Insert'
                }
            }
        }
    }
}
