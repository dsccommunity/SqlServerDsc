[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Invoke-SqlServerUpdateWebRequest' {
    Context 'When requesting servicing data' {
        BeforeAll {
            Mock -CommandName 'Invoke-WebRequest' -MockWith {
                [PSCustomObject] @{
                    Content = 'Microsoft release data'
                    Method  = $Method
                    Body    = $Body
                }
            }
        }

        It 'Should pass through the response to a read request' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Invoke-SqlServerUpdateWebRequest -Uri 'https://www.catalog.update.microsoft.com/Search.aspx'

                $mockResult.Content | Should-Be 'Microsoft release data'
                $mockResult.Method.ToString() | Should-Be 'Default'
            }
        }

        It 'Should send the supplied form data as a POST request' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Invoke-SqlServerUpdateWebRequest -Uri 'https://www.catalog.update.microsoft.com/DownloadDialog.aspx' -Body @{
                    updateIDs = 'fixture-id'
                }

                $mockResult.Method.ToString() | Should-Be 'Post'
                $mockResult.Body.updateIDs | Should-Be 'fixture-id'
            }
        }

        It 'Should skip writing an output file in a preview with Force' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'test-update.exe'
            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Invoke-SqlServerUpdateWebRequest -Uri 'https://download.microsoft.com/test-update.exe' -OutFile $MockFilePath -Force -WhatIf |
                    Should-BeNull
            }

            Should-NotInvoke -CommandName 'Invoke-WebRequest'
            Test-Path -LiteralPath $mockFilePath | Should-BeFalse
        }
    }

    Context 'When a request fails with a signed query in its error' {
        BeforeAll {
            Mock -CommandName 'Invoke-WebRequest' -MockWith {
                throw "Request failed for $Uri."
            }
        }

        It 'Should report the host without exposing the signed query' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockError = {
                    Invoke-SqlServerUpdateWebRequest -Uri 'https://download.microsoft.com/package.exe?signature=do-not-log'
                } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISSUWR0001,Invoke-SqlServerUpdateWebRequest'

                $mockError.TargetObject | Should-Be 'download.microsoft.com'
                ($mockError.ToString() -like '*do-not-log*') | Should-BeFalse
            }
        }
    }
}
