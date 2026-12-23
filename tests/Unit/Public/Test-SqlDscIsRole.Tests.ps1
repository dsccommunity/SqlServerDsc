[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscIsRole' -Tag 'Public' {
    Context 'When the principal collection is unavailable' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer.Roles = $null
        }

        It 'Should report the lookup failure and return false' {
            $result = Test-SqlDscIsRole -ServerObject $mockServer -Name 'Sales' -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors

            $result | Should-BeFalse
            $lookupErrors[-1].FullyQualifiedErrorId | Should-MatchString '^NullArray(,|$)'
        }
    }

    Context 'When the instance does not have the specified principal' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                    return @{
                        'JuniorDBA' = New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'JuniorDBA' -PassThru -Force
                    }
                } -PassThru -Force
        }

        It 'Should return $false' {
            $result = Test-SqlDscIsRole -ServerObject $mockServerObject -Name 'UnknownUser'

            $result | Should-BeFalse
        }
    }

    Context 'When the instance have the specified principal' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                    return @{
                        'JuniorDBA' = New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'JuniorDBA' -PassThru -Force
                    }
                } -PassThru -Force
        }

        It 'Should return $true' {
            $result = Test-SqlDscIsRole -ServerObject $mockServerObject -Name 'JuniorDBA'

            $result | Should-BeTrue
        }

        Context 'When passing ServerObject over the pipeline' {
            It 'Should return $true' {
                $result = $mockServerObject | Test-SqlDscIsRole -Name 'JuniorDBA'

                $result | Should-BeTrue
            }
        }
    }
}
