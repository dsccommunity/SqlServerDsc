[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Set-SqlDscMailProfile' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Set-SqlDscMailProfile').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Set-SqlDscMailProfile'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [-Name] <string> [[-Description] <string>] [[-PublicAccess] <string>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Set-SqlDscMailProfile'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('ServerObject')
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

    It 'Should declare the confirmation level' {
        $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscMailProfile').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
    }

    It 'Should declare the choices for PublicAccess' {
        $mockValidateSet = (Get-Command -Name 'Set-SqlDscMailProfile').Parameters['PublicAccess'].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected @('Private', 'Public', 'Default') -IgnoreOrder
    }

    Context 'When the SQL Server instance is available' {
        BeforeAll {
            Mock -CommandName Invoke-SqlDscQuery
        }

        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Operations')
            $mockProfile.Create()
        }

        It 'Should remove only public access' {
            $mockProfile.AddPrincipal('public', $false)

            $mockServer | Set-SqlDscMailProfile -Name Operations -PublicAccess Private -Force

            $mockProfile.RemovePrincipalCount | Should-Be 1
            $mockProfile.AlterCount | Should-Be 0
        }

        It 'Should change the default in place' {
            $mockProfile.AddPrincipal('public', $true)

            $mockServer | Set-SqlDscMailProfile -Name Operations -PublicAccess Public -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                $DatabaseName -eq 'msdb' -and $Query -like '*@profile_id=1, @is_default=0'
            }
            $mockProfile.RemovePrincipalCount | Should-Be 0
        }

        It 'Should apply the requested change' {
            $mockServer | Set-SqlDscMailProfile -Name Operations -Description Team -PublicAccess Default -Force

            $mockProfile.AddPrincipalCount | Should-Be 1
            $mockProfile.Principals.Rows[0].IsDefault | Should-BeTrue
            $mockProfile.AlterCount | Should-Be 1
        }

        It 'Should skip the write with Force and WhatIf' {
            $mockServer | Set-SqlDscMailProfile -Name Operations -Description Team -PublicAccess Default -Force -WhatIf

            $mockProfile.AddPrincipalCount | Should-Be 0
            $mockProfile.AlterCount | Should-Be 0
        }
    }
}
