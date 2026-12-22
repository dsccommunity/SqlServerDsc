[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-RSServiceState' {
    Context 'When getting service state with EnableWindowsService' {
        It 'Should return EnableWindowsService as $true and preserve current web service state' {
            InModuleScope -ScriptBlock {
                $mockConfiguration = [PSCustomObject] @{
                    InstanceName            = 'SSRS'
                    IsWindowsServiceEnabled = $false
                    IsWebServiceEnabled     = $true
                }

                $result = Get-RSServiceState -Configuration $mockConfiguration -EnableWindowsService

                $result | Should-HaveType ([System.Collections.Hashtable])
                $result.EnableWindowsService | Should-BeTrue
                $result.EnableWebService | Should-BeTrue
                $result.EnableReportManager | Should-BeTrue
            }
        }
    }

    Context 'When getting service state with DisableWindowsService' {
        It 'Should return EnableWindowsService as $false and preserve current web service state' {
            InModuleScope -ScriptBlock {
                $mockConfiguration = [PSCustomObject] @{
                    InstanceName            = 'SSRS'
                    IsWindowsServiceEnabled = $true
                    IsWebServiceEnabled     = $true
                }

                $result = Get-RSServiceState -Configuration $mockConfiguration -DisableWindowsService

                $result | Should-HaveType ([System.Collections.Hashtable])
                $result.EnableWindowsService | Should-BeFalse
                $result.EnableWebService | Should-BeTrue
                $result.EnableReportManager | Should-BeTrue
            }
        }
    }

    Context 'When getting service state with EnableWebService' {
        It 'Should return EnableWebService as $true and preserve current Windows service state' {
            InModuleScope -ScriptBlock {
                $mockConfiguration = [PSCustomObject] @{
                    InstanceName            = 'SSRS'
                    IsWindowsServiceEnabled = $true
                    IsWebServiceEnabled     = $false
                }

                $result = Get-RSServiceState -Configuration $mockConfiguration -EnableWebService

                $result | Should-HaveType ([System.Collections.Hashtable])
                $result.EnableWindowsService | Should-BeTrue
                $result.EnableWebService | Should-BeTrue
                $result.EnableReportManager | Should-BeTrue
            }
        }
    }

    Context 'When getting service state with DisableWebService' {
        It 'Should return EnableWebService as $false and preserve current Windows service state' {
            InModuleScope -ScriptBlock {
                $mockConfiguration = [PSCustomObject] @{
                    InstanceName            = 'SSRS'
                    IsWindowsServiceEnabled = $true
                    IsWebServiceEnabled     = $true
                }

                $result = Get-RSServiceState -Configuration $mockConfiguration -DisableWebService

                $result | Should-HaveType ([System.Collections.Hashtable])
                $result.EnableWindowsService | Should-BeTrue
                $result.EnableWebService | Should-BeFalse
                $result.EnableReportManager | Should-BeFalse
            }
        }
    }

    Context 'When getting service state without any switch parameters' {
        It 'Should preserve all current states' {
            InModuleScope -ScriptBlock {
                $mockConfiguration = [PSCustomObject] @{
                    InstanceName            = 'SSRS'
                    IsWindowsServiceEnabled = $true
                    IsWebServiceEnabled     = $false
                }

                $result = Get-RSServiceState -Configuration $mockConfiguration

                $result | Should-HaveType ([System.Collections.Hashtable])
                $result.EnableWindowsService | Should-BeTrue
                $result.EnableWebService | Should-BeFalse
                $result.EnableReportManager | Should-BeFalse
            }
        }
    }

    Context 'When both services are disabled and enabling Windows service' {
        It 'Should only enable Windows service' {
            InModuleScope -ScriptBlock {
                $mockConfiguration = [PSCustomObject] @{
                    InstanceName            = 'SSRS'
                    IsWindowsServiceEnabled = $false
                    IsWebServiceEnabled     = $false
                }

                $result = Get-RSServiceState -Configuration $mockConfiguration -EnableWindowsService

                $result | Should-HaveType ([System.Collections.Hashtable])
                $result.EnableWindowsService | Should-BeTrue
                $result.EnableWebService | Should-BeFalse
                $result.EnableReportManager | Should-BeFalse
            }
        }
    }

    Context 'When both services are enabled and disabling web service' {
        It 'Should only disable web service' {
            InModuleScope -ScriptBlock {
                $mockConfiguration = [PSCustomObject] @{
                    InstanceName            = 'SSRS'
                    IsWindowsServiceEnabled = $true
                    IsWebServiceEnabled     = $true
                }

                $result = Get-RSServiceState -Configuration $mockConfiguration -DisableWebService

                $result | Should-HaveType ([System.Collections.Hashtable])
                $result.EnableWindowsService | Should-BeTrue
                $result.EnableWebService | Should-BeFalse
                $result.EnableReportManager | Should-BeFalse
            }
        }
    }
}
