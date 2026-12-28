[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {
    $mockInitialize = {
        $script:mockResource = [SqlServerUpdatePackageFile] @{
            DestinationPath = $mockPath
            KB              = 'KB5042211'
        }
    }
}

Describe 'SqlServerUpdatePackageFile\Get()' -Tag 'Get' {
    It 'Should report a missing file independently of Set' {
        $mockPath = Join-Path -Path $TestDrive -ChildPath 'Missing.exe'
        InModuleScope -ScriptBlock $mockInitialize -Parameters @{ mockPath = $mockPath }
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $mockState = $script:mockResource.Get()

            $mockState.Ensure | Should-Be 'Absent'
        }
    }
}

Describe 'SqlServerUpdatePackageFile\Test()' -Tag 'Test' {
    BeforeAll {
        $mockPath = Join-Path -Path $TestDrive -ChildPath 'Existing.exe'
        Set-Content -LiteralPath $mockPath -Value 'test'
        InModuleScope -ScriptBlock $mockInitialize -Parameters @{ mockPath = $mockPath }
        Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith { return $true }
        Mock -CommandName Get-SqlDscServerUpdatePackage -MockWith { [PSCustomObject] @{ KB = 'KB5042211' } }
    }

    It 'Should accept only the selected update' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $script:mockResource.Test() | Should-BeTrue

            $script:mockResource.KB = 'KB5038325'
            $script:mockResource.Test() | Should-BeFalse
        }
    }

    It 'Should identify a URL by its package KB' {
        InModuleScope -ScriptBlock {
            $mockResource = [SqlServerUpdatePackageFile] @{
                DestinationPath = $script:mockResource.DestinationPath
                Url             = 'https://example.org/SQLServer2022-KB5042211-x64.exe'
            }

            Set-StrictMode -Version 1.0
            $mockResource.Test() | Should-BeTrue
        }
    }
}

Describe 'SqlServerUpdatePackageFile\Set()' -Tag 'Set' {
    BeforeAll {
        Mock -CommandName Save-SqlDscServerUpdatePackage -MockWith {
            Set-Content -LiteralPath $DestinationPath -Value $KB
            Get-Item -LiteralPath $DestinationPath
        }

        Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith {
            (Get-Content -LiteralPath $FilePath) -ne 'damaged'
        }

        Mock -CommandName Get-SqlDscServerUpdatePackage -MockWith {
            [PSCustomObject] @{ KB = Get-Content -LiteralPath $FilePath }
        }

        Mock -CommandName Remove-SqlDscServerUpdatePackageFile -MockWith {
            Remove-Item -LiteralPath $FilePath
        }
    }

    BeforeEach {
        $mockPath = Join-Path -Path $TestDrive -ChildPath 'Approved.exe'
        InModuleScope -ScriptBlock $mockInitialize -Parameters @{ mockPath = $mockPath }
    }

    It 'Should restore the package only once from <MockInitial>' -ForEach @(
        @{ MockInitial = 'missing' }
        @{ MockInitial = 'damaged' }
        @{ MockInitial = 'KB5038325' }
    ) {
        if ($MockInitial -ne 'missing')
        {
            Set-Content -LiteralPath $mockPath -Value $MockInitial
        }

        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $script:mockResource.Set()
            $script:mockResource.Test() | Should-BeTrue
            $script:mockResource.Set()
        }

        Should-Invoke -CommandName Save-SqlDscServerUpdatePackage -Exactly -Times 1 -Scope It -ParameterFilter {
            $KB -eq 'KB5042211' -and $Force
        }
        Should-NotInvoke -CommandName Remove-SqlDscServerUpdatePackageFile
    }

    It 'Should detect a package that arrived before enforcement' {
        Set-Content -LiteralPath $mockPath -Value 'KB5042211'
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $script:mockResource.Set()
        }

        Should-NotInvoke -CommandName Save-SqlDscServerUpdatePackage
    }

    It 'Should remove the selected package once' {
        Set-Content -LiteralPath $mockPath -Value 'KB5042211'
        InModuleScope -ScriptBlock {
            $script:mockResource.Ensure = 'Absent'
            Set-StrictMode -Version 1.0
            $script:mockResource.Set()
            $script:mockResource.Test() | Should-BeTrue
            $script:mockResource.Set()
        }

        Should-Invoke -CommandName Remove-SqlDscServerUpdatePackageFile -Exactly -Times 1 -Scope It
        Should-NotInvoke -CommandName Save-SqlDscServerUpdatePackage
    }

    Context 'When the destination cannot be read' {
        BeforeAll {
            Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith { throw 'Access denied' }
        }

        It 'Should stop before changing the file' {
            Set-Content -LiteralPath $mockPath -Value 'existing'
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
            }

            Should-NotInvoke -CommandName Save-SqlDscServerUpdatePackage
            Should-NotInvoke -CommandName Remove-SqlDscServerUpdatePackageFile
        }
    }
}

Describe 'SqlServerUpdatePackageFile\Export()' -Tag 'Export' {
    It 'Should warn and return no results without a directory' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $mockResult = [SqlServerUpdatePackageFile]::Export()

            $mockResult.Count | Should-Be 0
        }
    }

    It 'Should export no packages from an empty directory' {
        InModuleScope -Parameters @{ mockPath = $TestDrive } -ScriptBlock {
            $mockFilter = [SqlServerUpdatePackageFile] @{ Path = $mockPath }
            Set-StrictMode -Version 1.0
            $mockResult = [SqlServerUpdatePackageFile]::Export($mockFilter)

            $mockResult.Count | Should-Be 0
        }
    }

    Context 'When multiple packages are present' {
        BeforeAll {
            Mock -CommandName Find-SqlDscServerUpdatePackage -MockWith {
                [PSCustomObject] @{ KB = 'KB5038325'; FilePath = 'C:\Approved\CU.exe' }
                [PSCustomObject] @{ KB = 'KB5042211'; FilePath = 'C:\Approved\GDR.exe' }
            }
        }

        It 'Should export each destination and KB without credentials' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlServerUpdatePackageFile] @{ Path = 'C:\Approved' }
                Set-StrictMode -Version 1.0
                $mockResult = [SqlServerUpdatePackageFile]::Export($mockFilter)

                $mockResult.Count | Should-Be 2
                Should-BeCollection -Actual $mockResult.KB -Expected @('KB5038325', 'KB5042211') -IgnoreOrder
                foreach ($mockEntry in $mockResult)
                {
                    $mockEntry.SourceCredential | Should-BeNull
                    $mockEntry.Ensure | Should-Be 'Present'
                }
            }
        }
    }

    Context 'When discovery fails' {
        BeforeAll {
            Mock -CommandName Find-SqlDscServerUpdatePackage -MockWith { throw 'Access denied' }
        }

        It 'Should report the failure' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlServerUpdatePackageFile] @{ Path = 'C:\Approved' }
                Set-StrictMode -Version 1.0
                $null = { [SqlServerUpdatePackageFile]::Export($mockFilter) } | Should-Throw -AllowNonTerminatingError
            }
        }
    }
}
