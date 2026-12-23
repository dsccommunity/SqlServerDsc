[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscIsLogin' -Tag 'Public' {
    Context 'When the principal collection is unavailable' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer.Logins = $null
        }

        It 'Should report the lookup failure and return false' {
            $result = Test-SqlDscIsLogin -ServerObject $mockServer -Name 'Sales' -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors

            $result | Should-BeFalse
            $lookupErrors[-1].FullyQualifiedErrorId | Should-MatchString '^NullArray(,|$)'
        }
    }

    Context 'When the instance does not have the specified principal' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                    return @{
                        'DOMAIN\MyLogin' = New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'DOMAIN\MyLogin' -PassThru -Force
                    }
                } -PassThru -Force
        }

        It 'Should return $false' {
            $result = Test-SqlDscIsLogin -ServerObject $mockServerObject -Name 'UnknownUser'

            $result | Should-BeFalse
        }
    }

    Context 'When the instance have the specified principal' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                    return @{
                        'DOMAIN\MyLogin' = New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'DOMAIN\MyLogin' -PassThru -Force
                    }
                } -PassThru -Force
        }

        It 'Should return $true' {
            $result = Test-SqlDscIsLogin -ServerObject $mockServerObject -Name 'DOMAIN\MyLogin'

            $result | Should-BeTrue
        }

        Context 'When passing ServerObject over the pipeline' {
            It 'Should return $true' {
                $result = $mockServerObject | Test-SqlDscIsLogin -Name 'DOMAIN\MyLogin'

                $result | Should-BeTrue
            }
        }
    }
}
