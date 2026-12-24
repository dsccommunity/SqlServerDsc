[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Save-SqlDscSqlServerMediaFile' -Tag 'Public' {
    BeforeAll {
        $mockDestinationPath = Join-Path -Path $TestDrive -ChildPath 'media download [test]'
        $mockDestinationIso = Join-Path -Path $mockDestinationPath -ChildPath 'media.iso'
        $mockStagingPath = Join-Path -Path $mockDestinationPath -ChildPath 'extraction'
        $mockDownloader = Join-Path -Path $mockStagingPath -ChildPath 'media.exe'
        $mockStagedDownload = Join-Path -Path $mockStagingPath -ChildPath 'media.download'
        $mockExtractedIso = Join-Path -Path $mockStagingPath -ChildPath 'downloaded.iso'
        $mockMediaError = [System.IO.IOException]::new('Media operation failed')
        $mockCleanupError = [System.IO.IOException]::new('Could not remove temporary files')
        $mediaParameters = @{
            Url             = 'https://example.com/media.exe'
            DestinationPath = $mockDestinationPath
            Force           = $true
        }

        Mock -CommandName Test-Path -MockWith {
            if ($PathType -eq 'Container')
            {
                return $true
            }

            if ($MockFailure -eq 'Check')
            {
                throw $mockMediaError
            }

            return $MockFailure -eq 'RemoveDestination' -or $MockExistingDestination
        }

        Mock -CommandName New-Item -MockWith {
            if ($MockFailure -eq 'Prepare')
            {
                throw $mockMediaError
            }

            return [System.IO.DirectoryInfo]::new($mockStagingPath)
        }

        Mock -CommandName Invoke-WebRequest -MockWith {
            if ($MockFailure -in @('Download', 'DownloadAndCleanup'))
            {
                throw $mockMediaError
            }
        }

        Mock -CommandName Start-Process -MockWith {
            if ($MockFailure -eq 'Launch')
            {
                throw $mockMediaError
            }

            if ($MockFailure -eq 'ExitCode')
            {
                return [PSCustomObject] @{ ExitCode = 1 }
            }

            if ($MockFailure -ne 'MissingProcess')
            {
                return [PSCustomObject] @{ ExitCode = 0 }
            }
        }

        Mock -CommandName Get-ChildItem -MockWith {
            if ($MockFailure -eq 'List')
            {
                throw $mockMediaError
            }

            [System.IO.FileInfo]::new($mockDownloader)

            if ($MockFailure -eq 'StaleIso' -and $LiteralPath -eq $mockDestinationPath)
            {
                return [System.IO.FileInfo]::new((Join-Path -Path $mockDestinationPath -ChildPath 'stale.iso'))
            }

            if ($MockFailure -in @('NoIso', 'StaleIso'))
            {
                return
            }

            if ($MockFailure -in @('MultipleIso', 'MultipleIsoAndCleanup'))
            {
                [System.IO.FileInfo]::new((Join-Path -Path $mockStagingPath -ChildPath 'second.iso'))
            }

            return [System.IO.FileInfo]::new($mockExtractedIso)
        }

        Mock -CommandName Remove-Item -MockWith {
            if ($MockFailure -eq 'RemoveDestination' -and -not $Recurse)
            {
                throw $mockMediaError
            }

            if ($MockFailure -in @('Cleanup', 'DownloadAndCleanup', 'MultipleIsoAndCleanup') -and $Recurse)
            {
                throw $mockCleanupError
            }
        }

        Mock -CommandName Move-Item -MockWith {
            if ($MockFailure -eq 'Move')
            {
                throw $mockMediaError
            }
        }

        Mock -CommandName Get-Item -MockWith {
            if ($MockFailure -eq 'Result')
            {
                throw $mockMediaError
            }

            return [System.IO.FileInfo]::new($LiteralPath)
        }
    }

    BeforeDiscovery {
        $mockFailures = @(
            @{
                Scenario    = 'checking the destination fails'
                MockFailure = 'Check'
                Skipped     = @('New-Item', 'Invoke-WebRequest', 'Start-Process', 'Get-ChildItem', 'Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'removing the existing destination fails'
                MockFailure = 'RemoveDestination'
                Skipped     = @('New-Item', 'Invoke-WebRequest', 'Start-Process', 'Get-ChildItem', 'Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'creating the extraction directory fails'
                MockFailure = 'Prepare'
                Skipped     = @('Invoke-WebRequest', 'Start-Process', 'Get-ChildItem', 'Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'downloading the executable fails'
                MockFailure = 'Download'
                Cleanup     = $true
                Skipped     = @('Start-Process', 'Get-ChildItem', 'Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'starting the downloader fails'
                MockFailure = 'Launch'
                Cleanup     = $true
                Skipped     = @('Get-ChildItem', 'Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'the downloader exits with an unsupported code'
                MockFailure = 'ExitCode'
                Cleanup     = $true
                ErrorId     = 'SSDSSM0003'
                ExitCode    = 1
                Skipped     = @('Get-ChildItem', 'Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'the downloader returns no process'
                MockFailure = 'MissingProcess'
                Cleanup     = $true
                ErrorId     = 'SSDSSM0003'
                ExitCode    = $null
                Skipped     = @('Get-ChildItem', 'Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'the downloader produces no ISO'
                MockFailure = 'NoIso'
                Cleanup     = $true
                ErrorId     = 'SSDSSM0004'
                Skipped     = @('Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'only a pre-existing ISO is present'
                MockFailure = 'StaleIso'
                Cleanup     = $true
                ErrorId     = 'SSDSSM0004'
                Skipped     = @('Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'the downloader produces multiple ISOs'
                MockFailure = 'MultipleIso'
                Cleanup     = $true
                ErrorId     = 'SSDSSM0002'
                Skipped     = @('Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'listing the extracted files fails'
                MockFailure = 'List'
                Cleanup     = $true
                Skipped     = @('Move-Item', 'Get-Item')
            }
            @{
                Scenario    = 'renaming the ISO fails'
                MockFailure = 'Move'
                Cleanup     = $true
                Skipped     = @('Get-Item')
            }
            @{
                Scenario    = 'reading the output file fails'
                MockFailure = 'Result'
                Cleanup     = $true
                Skipped     = @()
            }
            @{
                Scenario    = 'cleaning up the temporary files fails'
                MockFailure = 'Cleanup'
                Cleanup     = $true
                Skipped     = @()
            }
            @{
                Scenario    = 'both downloading and cleaning up fail'
                MockFailure = 'DownloadAndCleanup'
                Cleanup     = $true
                Skipped     = @('Start-Process', 'Get-ChildItem', 'Move-Item', 'Get-Item')
            }
        )
    }

    Context 'When <Scenario>' -ForEach $mockFailures {
        BeforeAll {
            $primaryMockError = $mockMediaError

            if ($MockFailure -eq 'Cleanup')
            {
                $primaryMockError = $mockCleanupError
            }
        }

        It 'Should let a guarded caller catch the failure without receiving a file' {
            $mediaError = $null
            $mediaOutput = [System.Collections.Generic.List[object]]::new()

            try
            {
                Save-SqlDscSqlServerMediaFile @mediaParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mediaOutput.Add($_) }
            }
            catch
            {
                $mediaError = $_
            }

            $mediaOutput.Count | Should-Be 0

            if ($ErrorId)
            {
                $mediaError.FullyQualifiedErrorId | Should-Be "$ErrorId,Save-SqlDscSqlServerMediaFile"

                if ($ErrorId -eq 'SSDSSM0003')
                {
                    $message = InModuleScope -ScriptBlock {
                        $script:localizedData.Save_SqlDscSqlServerMediaFile_DownloaderExitFailed
                    }
                    [System.String]::IsNullOrEmpty($message) | Should-BeFalse
                    $mediaError.Exception.Message | Should-Be ($message -f $ExitCode)
                    $mediaError.CategoryInfo.Category | Should-Be ([System.Management.Automation.ErrorCategory]::InvalidResult)
                    $mediaError.TargetObject | Should-Be $mockDownloader
                    Should-Invoke -CommandName Start-Process -Exactly -Times 1 -Scope It
                }
                elseif ($ErrorId -eq 'SSDSSM0004')
                {
                    $message = InModuleScope -ScriptBlock {
                        $script:localizedData.Save_SqlDscSqlServerMediaFile_NoIsoFoundAfterDownload
                    }
                    $mediaError.Exception | Should-HaveType ([System.IO.FileNotFoundException])
                    [System.String]::IsNullOrEmpty($message) | Should-BeFalse
                    $mediaError.Exception.Message | Should-Be ($message -f $mockStagingPath)
                }
            }
            else
            {
                $mediaError.Exception | Should-HaveType ([System.IO.IOException])
                $mediaError.Exception.Message | Should-Be $primaryMockError.Message
            }

            if ($MockFailure -eq 'DownloadAndCleanup')
            {
                $cleanupMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.Save_SqlDscSqlServerMediaFile_CleanupFailed
                }
                $mediaError.ErrorDetails.Message | Should-Be ($cleanupMessage -f $mockMediaError.Message, $mockStagingPath, $mockCleanupError.Message)
            }

            foreach ($command in $Skipped)
            {
                Should-NotInvoke -CommandName $command
            }

            if ($Cleanup)
            {
                Should-Invoke -CommandName Remove-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Recurse -and $LiteralPath -eq $mockStagingPath
                }
            }
            else
            {
                Should-NotInvoke -CommandName Remove-Item -ParameterFilter { $Recurse }
            }
        }
    }

    BeforeDiscovery {
        $mockMultipleIsoCases = @(
            @{ Scenario = 'cleanup succeeds'; MockFailure = 'MultipleIso'; CleanupFails = $false }
            @{ Scenario = 'cleanup fails'; MockFailure = 'MultipleIsoAndCleanup'; CleanupFails = $true }
        )
    }

    Context 'When the downloader produces multiple ISOs and <Scenario>' -ForEach $mockMultipleIsoCases {
        It 'Should report the extraction failure and attempt staging cleanup' {
            $result = @(Save-SqlDscSqlServerMediaFile @mediaParameters -ErrorAction 'Continue' 2>&1)

            $message = InModuleScope -ScriptBlock {
                $script:localizedData.Save_SqlDscSqlServerMediaFile_MultipleFilesFoundAfterDownload
            }
            $result.Count | Should-Be 1
            $result[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $result[0].FullyQualifiedErrorId | Should-Be 'SSDSSM0002,Save-SqlDscSqlServerMediaFile'
            $result[0].Exception | Should-HaveType ([Microsoft.PowerShell.Commands.WriteErrorException])
            $result[0].Exception.Message | Should-Be $message
            $result[0].CategoryInfo.Category | Should-Be ([System.Management.Automation.ErrorCategory]::InvalidOperation)
            $result[0].TargetObject.FullName | Should-Be $mockDestinationPath

            if ($CleanupFails)
            {
                $cleanupMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.Save_SqlDscSqlServerMediaFile_CleanupFailed
                }
                $result[0].ErrorDetails.Message | Should-Be ($cleanupMessage -f $message, $mockStagingPath, $mockCleanupError.Message)
            }

            Should-Invoke -CommandName Start-Process -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-ChildItem -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockStagingPath -and $File
            }
            Should-NotInvoke -CommandName Move-Item
            Should-NotInvoke -CommandName Get-Item
            Should-Invoke -CommandName Remove-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $Recurse -and $LiteralPath -eq $mockStagingPath
            }
        }
    }

    Context 'When extraction succeeds' {
        BeforeAll {
            $mockExistingDestination = $true
        }

        It 'Should return the renamed ISO and remove the temporary directory' {
            $result = Save-SqlDscSqlServerMediaFile @mediaParameters -Language 'fr-FR'

            @($result).Count | Should-Be 1
            $result | Should-HaveType ([System.IO.FileInfo])
            $result.FullName | Should-Be $mockDestinationIso
            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Times 1 -Scope It -ParameterFilter {
                $OutFile -eq $mockDownloader
            }
            Should-Invoke -CommandName Start-Process -Exactly -Times 1 -Scope It -ParameterFilter {
                $Wait -and $PassThru -and $FilePath -eq $mockDownloader -and
                $ArgumentList -like '*/Language=fr-FR *' -and
                $ArgumentList -like ('*/MediaPath="{0}"' -f [System.Management.Automation.WildcardPattern]::Escape($mockStagingPath))
            }
            Should-Invoke -CommandName Get-ChildItem -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockStagingPath -and $File
            }
            Should-Invoke -CommandName Move-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockExtractedIso -and $Destination -eq $mockDestinationIso
            }
            Should-Invoke -CommandName Remove-Item -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Remove-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockDestinationIso -and -not $Recurse
            }
            Should-Invoke -CommandName Remove-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockStagingPath -and $Recurse
            }
        }
    }

    Context 'When the URL points to an ISO' {
        It 'Should return the direct download and preserve the caller preferences' {
            $previousProgressPreference = $ProgressPreference
            $previousProtocol = [System.Net.ServicePointManager]::SecurityProtocol
            $mockDestinationFile = Join-Path -Path $mockDestinationPath -ChildPath 'saved-download.bin'

            $directDownloadParameters = @{
                Url             = 'https://example.com/media.iso'
                DestinationPath = $mockDestinationPath
                FileName        = 'saved-download.bin'
                Quiet           = $true
                Confirm         = $false
            }
            $result = Save-SqlDscSqlServerMediaFile @directDownloadParameters

            @($result).Count | Should-Be 1
            $result.FullName | Should-Be $mockDestinationFile
            $ProgressPreference | Should-Be $previousProgressPreference
            [System.Net.ServicePointManager]::SecurityProtocol | Should-Be $previousProtocol
            Should-Invoke -CommandName New-Item -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Times 1 -Scope It -ParameterFilter {
                $OutFile -eq $mockStagedDownload
            }
            Should-Invoke -CommandName Move-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockStagedDownload -and $Destination -eq $mockDestinationFile -and -not $Force
            }
            Should-Invoke -CommandName Remove-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $Recurse -and $LiteralPath -eq $mockStagingPath
            }
            Should-NotInvoke -CommandName Start-Process
            Should-NotInvoke -CommandName Get-ChildItem
        }
    }

    Context 'When SkipExecution is specified' {
        It 'Should return the executable with the default executable name' {
            $result = Save-SqlDscSqlServerMediaFile @mediaParameters -SkipExecution

            @($result).Count | Should-Be 1
            $result.Name | Should-Be 'media.exe'
            Should-NotInvoke -CommandName Start-Process
            Should-NotInvoke -CommandName Get-ChildItem
        }

        It 'Should replace the specified extension before preparing the destination' {
            $mockExistingDestination = $true
            $mockDestinationFile = Join-Path -Path $mockDestinationPath -ChildPath 'saved-download.exe'

            $result = Save-SqlDscSqlServerMediaFile @mediaParameters -FileName 'saved-download.bin' -SkipExecution

            @($result).Count | Should-Be 1
            $result.FullName | Should-Be $mockDestinationFile
            Should-Invoke -CommandName Test-Path -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockDestinationFile
            }
            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Times 1 -Scope It -ParameterFilter {
                $OutFile -eq $mockStagedDownload
            }
            Should-Invoke -CommandName Move-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockStagedDownload -and $Destination -eq $mockDestinationFile -and -not $Force
            }
            Should-Invoke -CommandName Remove-Item -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Remove-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockDestinationFile -and -not $Recurse
            }
            Should-Invoke -CommandName Remove-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockStagingPath -and $Recurse
            }
            Should-NotInvoke -CommandName Start-Process
            Should-NotInvoke -CommandName Get-ChildItem
        }
    }

    BeforeDiscovery {
        $mockDirectDownloadCases = @(
            @{ Url = 'https://example.com/media.iso'; SkipExecution = $false }
            @{ Url = 'https://example.com/media.exe'; SkipExecution = $true }
        )
    }

    Context 'When downloading <Url> fails with SkipExecution <SkipExecution>' -ForEach $mockDirectDownloadCases {
        BeforeAll {
            $mockFailure = 'Download'
            $directDownloadParameters = @{
                Url             = $Url
                DestinationPath = $mockDestinationPath
                SkipExecution   = $SkipExecution
                Force           = $true
            }
        }

        It 'Should remove the partial download and report the download failure' {
            $mediaOutput = [System.Collections.Generic.List[object]]::new()

            $null = {
                Save-SqlDscSqlServerMediaFile @directDownloadParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mediaOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.IO.IOException]) -ExceptionMessage $mockMediaError.Message

            $mediaOutput.Count | Should-Be 0
            Should-Invoke -CommandName New-Item -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Times 1 -Scope It -ParameterFilter {
                $OutFile -eq $mockStagedDownload
            }
            Should-Invoke -CommandName Remove-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $Recurse -and $LiteralPath -eq $mockStagingPath
            }
            Should-NotInvoke -CommandName Remove-Item -ParameterFilter { -not $Recurse }
            Should-NotInvoke -CommandName Start-Process
            Should-NotInvoke -CommandName Get-ChildItem
            Should-NotInvoke -CommandName Move-Item
            Should-NotInvoke -CommandName Get-Item
        }
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Save-SqlDscSqlServerMediaFile').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Save-SqlDscSqlServerMediaFile'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-Url] <string> [-DestinationPath] <FileInfo> [[-FileName] <string>] [[-Language] <string>] [-Quiet] [-Force] [-SkipExecution] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'Save-SqlDscSqlServerMediaFile').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Save-SqlDscSqlServerMediaFile'
            MockParameterName  = 'Language'
            MockExpectedValues = @(
                'zh-CN'
                'zh-TW'
                'en-US'
                'fr-FR'
                'de-DE'
                'it-IT'
                'ja-JP'
                'ko-KR'
                'pt-BR'
                'ru-RU'
                'es-ES'
            )
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Save-SqlDscSqlServerMediaFile').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.IO.FileInfo') -IgnoreOrder
    }
}
