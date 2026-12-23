[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Save-SqlDscSqlServerMediaFile' -Tag 'Public' {
    Context 'When the existing destination file cannot be removed' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $true
            } -ParameterFilter {
                $Path -like '*.iso'
            }

            Mock -CommandName Remove-Item -MockWith {
                throw 'File in use'
            }
        }

        It 'Should stop before downloading the media' {
            $null = { Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.iso' -DestinationPath $TestDrive -Force } |
                Should-Throw -ExceptionMessage 'File in use'

            Should-NotInvoke -CommandName Invoke-WebRequest
        }
    }

    Context 'When the downloaded file cannot be retrieved' {
        BeforeAll {
            Mock -CommandName Get-Item -MockWith {
                throw 'File unavailable'
            } -ParameterFilter {
                $LiteralPath -like '*.iso'
            }
        }

        It 'Should propagate the failure' {
            $null = { Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.iso' -DestinationPath $TestDrive -Force } |
                Should-Throw -ExceptionMessage 'File unavailable'
        }
    }

    Context 'When the downloader returns a nonzero exit code' {
        BeforeAll {
            Mock -CommandName Start-Process -MockWith {
                return [PSCustomObject] @{ ExitCode = 1 }
            }
        }

        It 'Should report the failed download before renaming any file' {
            $null = { Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.exe' -DestinationPath $TestDrive -Force } |
                Should-Throw -FullyQualifiedErrorId 'SSDSSM0003,Save-SqlDscSqlServerMediaFile'

            Should-NotInvoke -CommandName Rename-Item
        }
    }

    Context 'When the downloader produces no ISO file' {
        BeforeAll {
            Mock -CommandName Get-Item
        }

        It 'Should report the missing ISO file' {
            $null = { Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.exe' -DestinationPath $TestDrive -Force } |
                Should-Throw -FullyQualifiedErrorId 'SSDSSM0004,Save-SqlDscSqlServerMediaFile'

            Should-NotInvoke -CommandName Rename-Item
        }
    }

    Context 'When the web request fails' {
        BeforeAll {
            Mock -CommandName Invoke-WebRequest -MockWith {
                throw 'Media operation failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.exe' -DestinationPath $TestDrive -Force } |
                Should-Throw -ExceptionMessage 'Media operation failed'

            Should-NotInvoke -CommandName Start-Process
        }
    }

    Context 'When starting the downloader fails' {
        BeforeAll {
            Mock -CommandName Start-Process -MockWith {
                throw 'Media operation failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.exe' -DestinationPath $TestDrive -Force } |
                Should-Throw -ExceptionMessage 'Media operation failed'

            Should-NotInvoke -CommandName Rename-Item
        }
    }

    Context 'When removing the downloader fails' {
        BeforeAll {
            Mock -CommandName Remove-Item -MockWith {
                throw 'Media operation failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.exe' -DestinationPath $TestDrive -Force } |
                Should-Throw -ExceptionMessage 'Media operation failed'

            Should-NotInvoke -CommandName Rename-Item
        }
    }

    Context 'When renaming the ISO file fails' {
        BeforeAll {
            Mock -CommandName Rename-Item -MockWith {
                throw 'Media operation failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.exe' -DestinationPath $TestDrive -Force } |
                Should-Throw -ExceptionMessage 'Media operation failed'
        }
    }

    Context 'When listing downloaded ISO files fails' {
        BeforeAll {
            Mock -CommandName Get-Item -MockWith {
                throw 'Media operation failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.exe' -DestinationPath $TestDrive -Force } |
                Should-Throw -ExceptionMessage 'Media operation failed'

            Should-NotInvoke -CommandName Rename-Item
        }
    }

    Context 'When checking the destination fails' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                throw 'Media operation failed'
            } -ParameterFilter {
                $Path -like '*.iso'
            }
        }

        It 'Should propagate the failure' {
            $null = { Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.exe' -DestinationPath $TestDrive -Force } |
                Should-Throw -ExceptionMessage 'Media operation failed'

            Should-NotInvoke -CommandName Invoke-WebRequest
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-Url] <string> [-DestinationPath] <FileInfo> [[-FileName] <string>] [[-Language] <string>] [-Quiet] [-Force] [-SkipExecution] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Save-SqlDscSqlServerMediaFile').ParameterSets |
            Where-Object -FilterScript {
                $_.Name -eq $mockParameterSetName
            } |
            Select-Object -Property @(
                @{
                    Name = 'ParameterSetName'
                    Expression = { $_.Name }
                },
                @{
                    Name = 'ParameterListAsString'
                    Expression = { $_.ToString() }
                }
            )

        $result.ParameterSetName | Should-Be $MockParameterSetName
        $result.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    BeforeAll {
        # Pester 6 no longer falls through to the real command when a later
        # -ParameterFilter mock doesn't match. Restore the Pester 5 behavior for
        # Test-Path so unmatched calls run the real cmdlet.
        Mock -CommandName Test-Path -MockWith {
            & (Get-Command -Name 'Test-Path' -CommandType Cmdlet) @PesterBoundParameters
        }

        # Mock the Invoke-WebRequest cmdlet to prevent actual downloads during testing
        Mock -CommandName Invoke-WebRequest

        # Mock the Start-Process cmdlet to prevent actual process execution during testing
        Mock -CommandName Start-Process -MockWith {
            return [PSCustomObject] @{ ExitCode = 0 }
        }

        # Mock the Remove-Item cmdlet to prevent actual file deletion during testing
        Mock -CommandName  Remove-Item

        # Mock the Rename-Item cmdlet to prevent actual file renaming during testing
        Mock -CommandName  Rename-Item

        <#
            Mock the Get-Item cmdlet to simulate both that there is no presence
            of a file in the destination path (Count property), and then that we
            successfully downloaded a file to the destination path (FullName property).
        #>
        Mock -CommandName  Get-Item -MockWith {
            return @{
                Count = 0
                FullName = 'C:\Temp\media.iso'
            }
        }

        # Define parameters for the function
        $Url = 'http://example.com/media.iso'
        $DestinationPath = $TestDrive
    }

    Context 'When the URL does not end with .exe' {
        It 'Should call Invoke-WebRequest to download the media file' {
            Save-SqlDscSqlServerMediaFile -Url $Url -DestinationPath $DestinationPath -Confirm:$false

            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Scope It -Times 1
        }
    }

    Context 'When the URL ends with .exe' {
        BeforeAll {
            $Url = "$Url.exe"

            Mock -CommandName Test-Path -MockWith {
                return $false
            } -ParameterFilter {
                $Path -eq (Join-Path -Path $DestinationPath -ChildPath 'media.iso')
            }
        }

        It 'Should call Invoke-WebRequest to download the executable file' {
            Save-SqlDscSqlServerMediaFile -Url $Url -DestinationPath $DestinationPath -Confirm:$false

            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Scope It -Times 1
        }

        It 'Should call Start-Process to initiate download using the downloaded executable file' {
            Save-SqlDscSqlServerMediaFile -Url $Url -DestinationPath $DestinationPath -Confirm:$false

            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
        }

        It 'Should call Remove-Item to remove the executable file' {
            Save-SqlDscSqlServerMediaFile -Url $Url -DestinationPath $DestinationPath -Confirm:$false

            Should-Invoke -CommandName Remove-Item -Exactly -Scope It -Times 1
        }

        It 'Should call Rename-Item to rename the downloaded ISO file to the specified name' {
            Save-SqlDscSqlServerMediaFile -Url $Url -DestinationPath $DestinationPath -Confirm:$false

            Should-Invoke -CommandName Rename-Item -Exactly -Scope It -Times 1
        }
    }

    Context 'When file is already present and should be overridden' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $true
            } -ParameterFilter {
                $Path -eq (Join-Path -Path $DestinationPath -ChildPath 'media.iso')
            }
        }

        It 'Should remove the existing file' {
            Mock -CommandName Invoke-WebRequest
            Mock -CommandName Remove-Item

            Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.iso' -DestinationPath $TestDrive -Force

            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Remove-Item -Exactly -Scope It -Times 1
        }
    }

    Context 'When the Force parameter is used' {
        It 'Should force the download of the media file' {
            Mock -CommandName Invoke-WebRequest

            Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.iso' -DestinationPath $TestDrive -Force

            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Scope It -Times 1
        }
    }

    Context 'When the Quiet parameter is used' {
        It 'Should download the media file silently' {
            Mock -CommandName Invoke-WebRequest

            Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.iso' -DestinationPath $TestDrive -Quiet  -Confirm:$false

            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Scope It -Times 1
        }
    }

    Context 'When the Language parameter is used' {
        It 'Should download the media file in the specified language' {
            Mock -CommandName Invoke-WebRequest

            Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.exe' -DestinationPath $TestDrive -Language 'fr-FR'  -Confirm:$false

            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Times 1
        }
    }

    Context 'When the same ISO file already exists and Force parameter is used' {
        BeforeAll {
            Mock -CommandName Get-Item -MockWith {
                return @(
                    @{
                        FullName = Join-Path -Path $DestinationPath -ChildPath 'media.iso'
                        Count = 1
                    }
                )
            } -ParameterFilter {
                $Path -eq "$DestinationPath/*.iso"
            }

            Mock -CommandName Test-Path -MockWith {
                return $true
            } -ParameterFilter {
                $Path -eq (Join-Path -Path $DestinationPath -ChildPath 'media.iso')
            }

            Mock -CommandName Invoke-WebRequest
            Mock -CommandName Remove-Item
        }

        It 'Should allow overwriting the existing file with Force parameter' {
            Save-SqlDscSqlServerMediaFile -Url 'https://example.com/media.iso' -DestinationPath $DestinationPath -Force

            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Remove-Item -Exactly -Scope It -Times 1
        }
    }

    Context 'When URL is an .exe and the same ISO file already exists with Force parameter' {
        BeforeAll {
            $exeUrl = 'https://example.com/installer.exe'

            Mock -CommandName Get-Item -MockWith {
                return @(
                    @{
                        FullName = Join-Path -Path $DestinationPath -ChildPath 'media.iso'
                        Count = 1
                    }
                )
            } -ParameterFilter {
                $Path -eq "$DestinationPath/*.iso"
            }

            Mock -CommandName Test-Path -MockWith {
                return $true
            } -ParameterFilter {
                $Path -eq (Join-Path -Path $DestinationPath -ChildPath 'media.iso')
            }

            Mock -CommandName Invoke-WebRequest
            Mock -CommandName Remove-Item
            Mock -CommandName Rename-Item
        }

        It 'Should allow overwriting the existing file with Force parameter' {
            Save-SqlDscSqlServerMediaFile -Url $exeUrl -DestinationPath $DestinationPath -Force

            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Remove-Item -Exactly -ParameterFilter {
                $Path -eq (Join-Path -Path $DestinationPath -ChildPath 'media.iso')
            } -Scope It -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Remove-Item -Exactly -ParameterFilter {
                $Path -eq (Join-Path -Path $DestinationPath -ChildPath 'media.exe')
            } -Scope It -Times 1
        }
    }
}
