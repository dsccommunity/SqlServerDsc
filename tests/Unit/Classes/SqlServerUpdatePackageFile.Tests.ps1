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
    Context 'When the current state cannot be read' {
        BeforeAll {
            Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith { throw 'Read failed' }
        }

        It 'Should propagate the failed read' {
            $mockFile = Join-Path -Path $TestDrive -ChildPath 'Unreadable.exe'
            Set-Content -LiteralPath $mockFile -Value 'test'
            InModuleScope -ScriptBlock $mockInitialize -Parameters @{ mockPath = $mockFile }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Get() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }
    It 'Should report a missing file independently of Set' {
        $mockPath = Join-Path -Path $TestDrive -ChildPath 'Missing.exe'
        InModuleScope -ScriptBlock $mockInitialize -Parameters @{ mockPath = $mockPath }
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $mockState = $script:mockResource.Get()

            $mockState.PSObject.Properties.Name | Should-NotContainCollection 'Valid'
            $mockState.DestinationPath | Should-Be $script:mockResource.DestinationPath
            $mockState._exist | Should-BeFalse
            $mockState.Reasons.Code | Should-ContainCollection 'SqlServerUpdatePackageFile:SqlServerUpdatePackageFile:_exist'
        }
    }

    Context 'When the file fails verification' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'Damaged.exe'
            Set-Content -LiteralPath $mockPath -Value 'damaged'
            Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith { return $false }
        }

        It 'Should report a verification failure for the present file' {
            InModuleScope -ScriptBlock $mockInitialize -Parameters @{ mockPath = $mockPath }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockState = $script:mockResource.Get()

                $mockState._exist | Should-BeTrue
                $mockState.Reasons | Should-BeCollection -Count 1
                $mockState.Reasons[0].Code | Should-Be 'SqlServerUpdatePackageFile:SqlServerUpdatePackageFile:PackageVerificationFailed'
                $mockExpectedReason = $script:mockResource.localizedData.PackageVerificationFailed -f $script:mockResource.DestinationPath
                $mockState.Reasons[0].Phrase | Should-Be $mockExpectedReason
            }
        }
    }

    Context 'When the destination contains a verified package' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'Verified.exe'
            Set-Content -LiteralPath $mockPath -Value 'test'
            Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith { return $true }
            Mock -CommandName Get-SqlDscServerUpdatePackage -MockWith { [PSCustomObject] @{ KB = 'KB5042211' } }
        }

        It 'Should report the file and its KB with only the destination path' {
            InModuleScope -Parameters @{ mockPath = $mockPath } -ScriptBlock {
                $mockResource = [SqlServerUpdatePackageFile] @{ DestinationPath = $mockPath }
                Set-StrictMode -Version 1.0
                $mockState = $mockResource.Get()

                $mockState._exist | Should-BeTrue
                $mockState.KB | Should-Be 'KB5042211'
                $mockState.Reasons | Should-BeCollection -Count 1
                $mockState.Reasons[0].Code | Should-Be 'SqlServerUpdatePackageFile:SqlServerUpdatePackageFile:SourceRequired'
            }
        }

        It 'Should report the KB difference for a package from another update' {
            InModuleScope -Parameters @{ mockPath = $mockPath } -ScriptBlock {
                $mockResource = [SqlServerUpdatePackageFile] @{
                    DestinationPath = $mockPath
                    KB              = 'KB5038325'
                }

                Set-StrictMode -Version 1.0
                $mockState = $mockResource.Get()

                $mockState.KB | Should-Be 'KB5042211'
                $mockState.Reasons | Should-BeCollection -Count 1
                $mockState.Reasons[0].Code | Should-Be 'SqlServerUpdatePackageFile:SqlServerUpdatePackageFile:KB'
            }
        }

        It 'Should return empty reasons for the approved package' {
            InModuleScope -ScriptBlock $mockInitialize -Parameters @{ mockPath = $mockPath }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockState = $script:mockResource.Get()

                $mockState.Reasons | Should-BeCollection -Count 0
            }
        }
    }
}

Describe 'SqlServerUpdatePackageFile\Test()' -Tag 'Test' {
    Context 'When the current state cannot be read' {
        BeforeAll {
            Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith { throw 'Read failed' }
        }

        It 'Should propagate the failed read' {
            $mockFile = Join-Path -Path $TestDrive -ChildPath 'Unreadable.exe'
            Set-Content -LiteralPath $mockFile -Value 'test'
            InModuleScope -ScriptBlock $mockInitialize -Parameters @{ mockPath = $mockFile }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Test() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }
    It 'Should accept a mirror URL with the original package name at the destination' {
        $mockFile = Join-Path -Path $TestDrive -ChildPath 'SQLServer2022-KB5042211-x64.exe'
        Set-Content -LiteralPath $mockFile -Value 'test'
        InModuleScope -Parameters @{ mockFile = $mockFile } -ScriptBlock {
            $mockPackage = [SqlServerUpdatePackageFile] @{
                DestinationPath = $mockFile
                Url             = 'https://example.org/release.exe'
            }

            Set-StrictMode -Version 1.0
            $mockPackage.Test() | Should-BeTrue
        }
    }

    It 'Should reject a drive-relative file path' {
        InModuleScope -ScriptBlock {
            $mockPackage = [SqlServerUpdatePackageFile] @{
                DestinationPath = 'C:update.exe'
                KB              = 'KB5042211'
            }

            Set-StrictMode -Version 1.0
            $null = { $mockPackage.Test() } | Should-Throw -AllowNonTerminatingError
        }
    }
    BeforeAll {
        $mockPath = Join-Path -Path $TestDrive -ChildPath 'Existing.exe'
        Set-Content -LiteralPath $mockPath -Value 'test'
        Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith { return $true }
        Mock -CommandName Get-SqlDscServerUpdatePackage -MockWith { [PSCustomObject] @{ KB = 'KB5042211' } }
    }

    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize -Parameters @{ mockPath = $mockPath }
    }

    Context 'When removal is requested without a package source' {
        It 'Should detect only the presence of the file' {
            InModuleScope -ScriptBlock {
                $mockRemoval = [SqlServerUpdatePackageFile] @{
                    DestinationPath = $script:mockResource.DestinationPath
                    _exist          = $false
                }

                Set-StrictMode -Version 1.0
                $mockRemoval.Test() | Should-BeFalse
                $mockRemoval.DestinationPath = Join-Path -Path $TestDrive -ChildPath 'Missing.exe'
                $mockRemoval.KB = 'KB5038325'
                $mockRemoval.Test() | Should-BeTrue
            }
        }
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

    Context 'When the destination directory is missing' {
        It 'Should report the missing directory before it requests a download' {
            InModuleScope -ScriptBlock {
                $script:mockResource.DestinationPath = Join-Path -Path $TestDrive -ChildPath 'Missing/Approved.exe'
                Set-StrictMode -Version 1.0
                $mockError = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
                $mockError.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            }

            Should-NotInvoke -CommandName Save-SqlDscServerUpdatePackage
            Should-NotInvoke -CommandName Remove-SqlDscServerUpdatePackageFile
        }

        It 'Should publish the package if another resource creates the directory' {
            InModuleScope -ScriptBlock {
                $mockDirectory = Join-Path -Path $TestDrive -ChildPath 'NewDirectory'
                $script:mockResource.DestinationPath = Join-Path -Path $mockDirectory -ChildPath 'Approved.exe'

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
                $null = New-Item -Path $mockDirectory -ItemType Directory -ErrorAction 'Stop'
                $script:mockResource.Set()
            }

            Should-Invoke -CommandName Save-SqlDscServerUpdatePackage -Exactly -Times 1 -Scope It
        }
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
            $mockRemoval = [SqlServerUpdatePackageFile] @{
                DestinationPath = $script:mockResource.DestinationPath
                _exist          = $false
            }

            Set-StrictMode -Version 1.0
            $mockRemoval.Set()
            $mockRemoval.Set()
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
    Context 'When the filter requests absent objects' {
        It 'Should reject the filter' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlServerUpdatePackageFile] @{ _exist = $false }
                $mockMessage = $mockFilter.localizedData.InvalidFilter

                Set-StrictMode -Version 1.0
                $null = { [SqlServerUpdatePackageFile]::Export($mockFilter) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }
        }
    }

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
                    $mockEntry._exist | Should-BeTrue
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
