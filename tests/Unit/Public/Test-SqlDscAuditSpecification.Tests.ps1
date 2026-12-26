[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Test-SqlDscAuditSpecification' -Tag 'Public' {
    BeforeDiscovery {
        $mockSets = @(
            @{
                MockCommandName                = 'Test-SqlDscAuditSpecification'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedParameters         = '[-ServerObject] <Server> [-Name] <string> [<CommonParameters>]'
                MockExpectedPipelineParameters = @('ServerObject')
            }
        )
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Test-SqlDscAuditSpecification').ParameterSets.Count | Should-Be 1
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
        $mockOutputTypes = @((Get-Command -Name 'Test-SqlDscAuditSpecification').OutputType | Select-Object -ExpandProperty Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
    }

    Context 'When server collations differ' {
        BeforeAll {
            $mockExact = [Microsoft.SqlServer.Management.Smo.Server]::new('Exact')
            $mockFolded = [Microsoft.SqlServer.Management.Smo.Server]::new('Folded')
            $mockFolded.ServerAuditSpecifications.NameComparer = [System.StringComparer]::OrdinalIgnoreCase

            foreach ($mockServer in @($mockExact, $mockFolded))
            {
                $mockItem = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockServer, 'Logins')
                $mockServer.ServerAuditSpecifications.Add($mockItem)
            }
        }

        It 'Should report absence and presence in input order' {
            $mockResult = @($mockExact, $mockFolded | Test-SqlDscAuditSpecification -Name 'logins')

            Should-BeCollection -Actual $mockResult -Expected @($false, $true)
        }
    }

    Context 'When a read fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.ServerAuditSpecifications.MockRefreshException = 'Read failed'
        }

        It 'Should report the failure before returning false' {
            $mockResult = @($mockServer | Test-SqlDscAuditSpecification -Name 'Logins' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-BeLikeString '*Read failed*'
            $mockResult[1] | Should-BeFalse
        }

        It 'Should stop before the next server with ErrorAction Stop' {
            $mockNext = [Microsoft.SqlServer.Management.Smo.Server]::new()

            $null = { $mockServer, $mockNext | Test-SqlDscAuditSpecification -Name 'Logins' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Read failed*'

            $mockNext.ServerAuditSpecifications.RefreshCount | Should-Be 0
        }
    }
}
