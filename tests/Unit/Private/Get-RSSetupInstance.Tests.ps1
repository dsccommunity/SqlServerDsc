[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {
    InModuleScope -ScriptBlock {
        # Get-CimInstance is unavailable on macOS.
        function script:Get-CimInstance
        {
            [CmdletBinding()]
            param
            (
                [Parameter()]
                [System.String]
                $Namespace,

                [Parameter()]
                [System.String]
                $ClassName,

                [Parameter()]
                [System.String]
                $Filter
            )

            throw 'Unexpected CIM query'
        }
    }
}

AfterAll {
    InModuleScope -ScriptBlock {
        Remove-Item -Path 'function:script:Get-CimInstance' -Force
    }
}

Describe 'Get-RSSetupInstance' {
    BeforeAll {
        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            return [PSCustomObject] @{
                InstanceName = 'SSRS'
                InstanceId   = 'SSRS'
            }
        } -ParameterFilter {
            $InstanceName -eq 'SSRS' -and $ServiceType -eq 'ReportingServices'
        }

        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            throw 'Unexpected instance lookup'
        }

        Mock -CommandName Get-RegistryPropertyValue -MockWith {
            switch ($Name)
            {
                'CurrentVersion' { return '16.0.1.0' }
                'ProductVersion' { return '16.0.2.0' }
                default { throw 'Unexpected registry read' }
            }
        } -ParameterFilter {
            $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\MSSQLServer\CurrentVersion'
        }

        Mock -CommandName Get-RegistryPropertyValue -MockWith {
            throw 'Unexpected registry path'
        }

        Mock -CommandName Get-CimInstance -MockWith {
            throw 'Unexpected CIM query'
        }
    }

    Context 'When reading the edition ID' {
        BeforeAll {
            Mock -CommandName Get-CimInstance -MockWith {
                return [PSCustomObject] @{
                    EditionID              = 2176971986
                    EditionName            = 'Standard'
                    IsSharePointIntegrated = $false
                    InstanceId             = 'SSRS'
                }
            } -ParameterFilter {
                $Namespace -eq 'root\Microsoft\SqlServer\ReportServer\RS_SSRS\v16' -and
                $ClassName -eq 'MSReportServer_Instance' -and $Filter -eq "InstanceId='SSRS'"
            }
        }

        It 'Should read the current version and query the matching CIM instance' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = Get-RSSetupInstance -InstanceName 'SSRS' -Property 'EditionID'

                $result.EditionID | Should-Be 2176971986
                $result.CurrentVersion | Should-Be '16.0.1.0'
                $result.ProductVersion | Should-BeNull
            }

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-CimInstance -Exactly -Times 1 -Scope It
        }
    }

    Context 'When reading the product version' {
        It 'Should read just the product version from the registry' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = Get-RSSetupInstance -InstanceName 'SSRS' -Property 'ProductVersion'

                $result.ProductVersion | Should-Be '16.0.2.0'
                $result.CurrentVersion | Should-BeNull
            }

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-CimInstance
        }
    }
}
