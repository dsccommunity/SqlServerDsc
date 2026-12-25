[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscAuditSpecification' -Tag 'Public' {
    BeforeDiscovery {
        $mockSets = @(
            @{
                MockCommandName                = 'Get-SqlDscAuditSpecification'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedParameters         = '[-ServerObject] <Server> [[-Name] <string>] [<CommonParameters>]'
                MockExpectedPipelineParameters = @('ServerObject')
            }
        )
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Get-SqlDscAuditSpecification').ParameterSets.Count | Should-Be 1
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
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscAuditSpecification').OutputType | Select-Object -ExpandProperty Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('Microsoft.SqlServer.Management.Smo.ServerAuditSpecification') -IgnoreOrder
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

        It 'Should return only the matching specification and refresh its cached details' {
            $mockResult = @($mockExact, $mockFolded | Get-SqlDscAuditSpecification -Name 'logins')

            $mockResult.Count | Should-Be 1
            $mockResult[0].Parent.Name | Should-Be 'Folded'
            $mockResult[0].RefreshCount | Should-Be 1
        }

        It 'Should list both specifications without a name filter' {
            $mockResult = @($mockExact, $mockFolded | Get-SqlDscAuditSpecification)

            Should-BeCollection -Actual $mockResult.Parent.Name -Expected @('Exact', 'Folded')
        }
    }

    Context 'When a server cannot refresh its collection' {
        It 'Should report the failure and continue with the next server' {
            $mockFailed = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockFailed.ServerAuditSpecifications.MockRefreshException = 'Read failed'
            $mockNext = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNext.ServerAuditSpecifications.Add([Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockNext, 'Logins'))

            $mockResult = @($mockFailed, $mockNext | Get-SqlDscAuditSpecification -Name 'Logins' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-BeLikeString '*Read failed*'
            $mockResult[1].Name | Should-Be 'Logins'
        }
    }

    Context 'When the first of two specifications on one server cannot return its groups' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockFailed = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockServer, 'Logins')
            $mockFailed.MockReadException = 'Groups unavailable'
            $mockNext = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockServer, 'Backups')
            $mockServer.ServerAuditSpecifications.Add($mockFailed)
            $mockServer.ServerAuditSpecifications.Add($mockNext)
        }

        It 'Should report the error and return the next specification' {
            $mockResult = @($mockServer | Get-SqlDscAuditSpecification -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-BeLikeString '*Groups unavailable*'
            $mockResult[1].Name | Should-Be 'Backups'
        }

        It 'Should stop before reading the next specification with ErrorAction Stop' {
            $mockError = { $mockServer | Get-SqlDscAuditSpecification -ErrorAction 'Stop' } | Should-Throw

            $mockError.Exception.Message | Should-BeLikeString '*Groups unavailable*'
            $mockNext.RefreshCount | Should-Be 0
        }
    }

    Context 'When reading the action groups fails' {
        It 'Should skip the incomplete result and read the next server' {
            $mockFailed = [Microsoft.SqlServer.Management.Smo.Server]::new('First')
            $mockItem = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockFailed, 'Logins')
            $mockItem.MockReadException = 'Groups unavailable'
            $mockFailed.ServerAuditSpecifications.Add($mockItem)
            $mockNext = [Microsoft.SqlServer.Management.Smo.Server]::new('Next')
            $mockNext.ServerAuditSpecifications.Add([Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockNext, 'Logins'))

            $mockResult = @($mockFailed, $mockNext | Get-SqlDscAuditSpecification -Name 'Logins' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-BeLikeString '*Groups unavailable*'
            $mockResult[1].Parent.Name | Should-Be 'Next'
        }
    }
}
