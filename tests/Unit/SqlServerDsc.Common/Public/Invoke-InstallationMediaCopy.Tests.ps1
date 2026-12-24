<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()


Describe 'SqlServerDsc.Common\Invoke-InstallationMediaCopy' -Tag 'InvokeInstallationMediaCopy' {
    BeforeAll {
        $mockSourcePathGuid = 'cc719562-0f46-4a16-8605-9f8a47c70402'
        $mockDestinationPath = 'C:\Users\user\AppData\Local\Temp'

        $mockShareCredentialUserName = 'COMPANY\SqlAdmin'
        $mockShareCredentialPassword = 'dummyPassW0rd'
        $mockShareCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @(
            $mockShareCredentialUserName,
            ($mockShareCredentialPassword | ConvertTo-SecureString -AsPlainText -Force)
        )

        $mockGetTemporaryFolder = {
            return $mockDestinationPath
        }

        $mockNewGuid = {
            return New-Object -TypeName Object |
                Add-Member -MemberType NoteProperty -Name 'Guid' -Value $mockSourcePathGuid -PassThru -Force
        }

        Mock -CommandName Connect-UncPath
        Mock -CommandName Disconnect-UncPath
        Mock -CommandName Copy-ItemWithRobocopy
        Mock -CommandName Get-TemporaryFolder -MockWith $mockGetTemporaryFolder
        Mock -CommandName New-Guid -MockWith $mockNewGuid
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Invoke-InstallationMediaCopy').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Invoke-InstallationMediaCopy'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-SourcePath] <string> [-SourceCredential] <pscredential> [-PassThru] [<CommonParameters>]'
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

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Invoke-InstallationMediaCopy').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String') -IgnoreOrder
        }
    }

    Context 'When invoking installation media copy, using SourcePath containing leaf' {
        BeforeAll {
            $mockSourcePathUNCWithLeaf = '\\server\share\leaf'

            Mock -CommandName Join-Path -MockWith {
                return $mockDestinationPath + '\leaf'
            }
        }

        It 'Should call the correct mocks' {
            $invokeInstallationMediaCopyParameters = @{
                SourcePath       = $mockSourcePathUNCWithLeaf
                SourceCredential = $mockShareCredential
            }

            $null = Invoke-InstallationMediaCopy @invokeInstallationMediaCopyParameters -ErrorAction 'Stop'

            Should-Invoke -CommandName Connect-UncPath -Exactly -Scope It -Times 1
            Should-Invoke -CommandName New-Guid -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Get-TemporaryFolder -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Copy-ItemWithRobocopy -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Disconnect-UncPath -Exactly -Scope It -Times 1
        }

        It 'Should return the correct destination path' {
            $invokeInstallationMediaCopyParameters = @{
                SourcePath       = $mockSourcePathUNCWithLeaf
                SourceCredential = $mockShareCredential
                PassThru         = $true
            }

            $invokeInstallationMediaCopyResult = Invoke-InstallationMediaCopy @invokeInstallationMediaCopyParameters

            $invokeInstallationMediaCopyResult | Should-Be ('{0}\leaf' -f $mockDestinationPath)
        }
    }

    Context 'When invoking installation media copy, using SourcePath containing a second leaf' {
        BeforeAll {
            $mockSourcePathUNCWithLeaf = '\\server\share\leaf\secondleaf'

            Mock -CommandName Join-Path -MockWith {
                return $mockDestinationPath + '\secondleaf'
            }
        }

        It 'Should call the correct mocks' {
            $invokeInstallationMediaCopyParameters = @{
                SourcePath       = $mockSourcePathUNCWithLeaf
                SourceCredential = $mockShareCredential
            }

            $null = Invoke-InstallationMediaCopy @invokeInstallationMediaCopyParameters -ErrorAction 'Stop'

            Should-Invoke -CommandName Connect-UncPath -Exactly -Scope It -Times 1
            Should-Invoke -CommandName New-Guid -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Get-TemporaryFolder -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Copy-ItemWithRobocopy -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Disconnect-UncPath -Exactly -Scope It -Times 1
        }

        It 'Should return the correct destination path' {
            $invokeInstallationMediaCopyParameters = @{
                SourcePath       = $mockSourcePathUNCWithLeaf
                SourceCredential = $mockShareCredential
                PassThru         = $true
            }

            $invokeInstallationMediaCopyResult = Invoke-InstallationMediaCopy @invokeInstallationMediaCopyParameters

            $invokeInstallationMediaCopyResult | Should-Be ('{0}\secondleaf' -f $mockDestinationPath)
        }
    }

    Context 'When invoking installation media copy, using SourcePath without a leaf' {
        BeforeAll {
            $mockSourcePathUNC = '\\server\share'

            Mock -CommandName Join-Path -MockWith {
                return $mockDestinationPath + '\' + $mockSourcePathGuid
            }
        }

        It 'Should call the correct mocks' {
            $invokeInstallationMediaCopyParameters = @{
                SourcePath       = $mockSourcePathUNC
                SourceCredential = $mockShareCredential
            }

            $null = Invoke-InstallationMediaCopy @invokeInstallationMediaCopyParameters -ErrorAction 'Stop'

            Should-Invoke -CommandName Connect-UncPath -Exactly -Scope It -Times 1
            Should-Invoke -CommandName New-Guid -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-TemporaryFolder -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Copy-ItemWithRobocopy -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Disconnect-UncPath -Exactly -Scope It -Times 1
        }

        It 'Should return the correct destination path' {
            $invokeInstallationMediaCopyParameters = @{
                SourcePath       = $mockSourcePathUNC
                SourceCredential = $mockShareCredential
                PassThru         = $true
            }

            $invokeInstallationMediaCopyResult = Invoke-InstallationMediaCopy @invokeInstallationMediaCopyParameters
            $invokeInstallationMediaCopyResult | Should-Be ('{0}\{1}' -f $mockDestinationPath, $mockSourcePathGuid)
        }
    }
}
