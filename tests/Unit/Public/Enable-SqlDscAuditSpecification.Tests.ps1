[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Enable-SqlDscAuditSpecification' -Tag 'Public' {
    BeforeDiscovery {
        $mockSets = @(
            @{
                MockCommandName                = 'Enable-SqlDscAuditSpecification'
                MockParameterSetName           = 'ServerObject'
                MockExpectedParameters         = '-ServerObject <Server> -Name <string> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Enable-SqlDscAuditSpecification'
                MockParameterSetName           = 'AuditSpecificationObject'
                MockExpectedParameters         = '-AuditSpecificationObject <ServerAuditSpecification> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
                MockExpectedPipelineParameters = @('AuditSpecificationObject')
            }
        )
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Enable-SqlDscAuditSpecification').ParameterSets.Count | Should-Be 2
    }

    It 'Should use ServerObject as the default parameter set' {
        (Get-Command -Name 'Enable-SqlDscAuditSpecification').DefaultParameterSet | Should-Be 'ServerObject'
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach $mockSets {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach $mockSets {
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
        $mockOutputTypes = @((Get-Command -Name 'Enable-SqlDscAuditSpecification').OutputType | Select-Object -ExpandProperty Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @() -IgnoreOrder
    }

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'Enable-SqlDscAuditSpecification').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    BeforeEach {
        $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new('Finance')
        $mockItem = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockServer, 'Logins')
        $mockItem.Enabled = $false
        $mockServer.ServerAuditSpecifications.Add($mockItem)
    }

    Context 'When the caller supplies the specification' {
        It 'Should enable the specification only once' {
            $mockItem | Enable-SqlDscAuditSpecification -Force
            $mockItem | Enable-SqlDscAuditSpecification -Force

            $mockItem.EnableCount | Should-Be 1
            $mockItem.DisableCount | Should-Be 0
        }

        It 'Should skip the change with Force and WhatIf' {
            Enable-SqlDscAuditSpecification -AuditSpecificationObject $mockItem -Force -WhatIf

            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should refresh a previously correct state before deciding to skip the change' {
            $mockItem.Enabled = $true
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Refresh -Force -Value {
                $this.Enabled = $false
            }

            $mockItem | Enable-SqlDscAuditSpecification -Force

            $mockItem.EnableCount | Should-Be 1
        }
    }

    Context 'When server collations differ' {
        It 'Should report a missing name and update the matching server' {
            $mockOther = [Microsoft.SqlServer.Management.Smo.Server]::new('Other')
            $mockOther.ServerAuditSpecifications.NameComparer = [System.StringComparer]::OrdinalIgnoreCase
            $mockMatch = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockOther, 'Logins')
            $mockMatch.Enabled = $false
            $mockOther.ServerAuditSpecifications.Add($mockMatch)

            $mockResult = @($mockServer, $mockOther | Enable-SqlDscAuditSpecification -Name 'logins' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0].FullyQualifiedErrorId | Should-BeLikeString 'ESDAS0004*'
            $mockItem.EnableCount | Should-Be 0
            $mockMatch.EnableCount | Should-Be 1
        }
    }

    Context 'When SQL Server reports an error' {
        It 'Should propagate a failed lookup without changing the specification' {
            $mockServer.ServerAuditSpecifications.MockRefreshException = 'Read failed'

            $null = { $mockServer | Enable-SqlDscAuditSpecification -Name 'Logins' -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Read failed*'

            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should stop before the next specification with ErrorAction Stop' {
            $mockItem.MockEnableException = 'Write failed'
            $mockNext = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockServer, 'Other')
            $mockNext.Enabled = $false

            $null = { $mockItem, $mockNext | Enable-SqlDscAuditSpecification -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Write failed*'

            $mockNext.EnableCount | Should-Be 0
        }
    }
}
