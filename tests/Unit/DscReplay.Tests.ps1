[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }
}

BeforeAll {
    $script:oldDelay = $env:DSC_REPLAY_DELAY_SECONDS
    $script:oldCI = $env:SqlServerDscCI
    $env:SqlServerDscCI = $true
    $script:moduleName = 'DscReplay'
    Import-Module -Name "$PSScriptRoot/../TestHelpers/DscReplay.psm1" -Force -ErrorAction Stop

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:moduleName
}

AfterAll {
    $env:DSC_REPLAY_DELAY_SECONDS = $script:oldDelay
    $env:SqlServerDscCI = $script:oldCI
    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')
    Remove-Module -Name $script:moduleName
}

Describe 'ConvertTo-DscReplayEvent' {
    Context 'When only the DSC message identifies a deleted registry key' {
        It 'Should detect DSC event <Id> without a Win32 error code' -ForEach @(
            @{ Id = 4097; Code = '' }
            @{ Id = 4252; Code = '2' }
        ) {
            $record = [PSCustomObject] @{
                TimeCreated = [System.DateTime]::UtcNow
                Id          = $Id
                Message     = 'Illegal operation attempted on a registry key that has been marked for deletion.'
                Xml         = '<Event><EventData><Data Name="ErrorCode">{0}</Data></EventData></Event>' -f $Code
            }

            $record | Add-Member -MemberType ScriptMethod -Name ToXml -Value { return $this.Xml }
            $result = ConvertTo-DscReplayEvent -Event $record -Accounts @{}

            $result.RegistryKeyDeleted | Should-BeTrue
        }
    }

    Context 'When a Windows event has a numeric code' {
        It 'Should classify <Field> <Code> and keep private event data out of the summary' -ForEach @(
            @{ Field = 'errorCode'; Code = '1018'; Deleted = $true }
            @{ Field = 'Win32ErrorCode'; Code = '0x3FA'; Deleted = $true }
            @{ Field = 'StatusCode'; Code = '0x000003fa'; Deleted = $true }
            @{ Field = 'HResult'; Code = '0x800703fa'; Deleted = $true }
            @{ Field = 'HResult'; Code = '-2147023878'; Deleted = $true }
            @{ Field = 'HResult'; Code = '2147943418'; Deleted = $true }
            @{ Field = 'errorCode'; Code = '2'; Deleted = $false }
            @{ Field = 'Other'; Code = '1018'; Deleted = $false }
            @{ Field = 'errorCode'; Code = '10180'; Deleted = $false }
        ) {
            $record = [PSCustomObject] @{
                TimeCreated       = [System.DateTime]::UtcNow
                RecordId          = 1018
                Message           = 'PRIVATE'
                RelatedActivityId = [System.Guid]::NewGuid()
                Xml               = '<Event><EventData><Data Name="{0}">{1}</Data><Data>HKU\S-1-5-21-555\PRIVATE</Data></EventData></Event>' -f $Field, $Code
            }

            $record | Add-Member -MemberType ScriptMethod -Name ToXml -Value { return $this.Xml }
            $result = ConvertTo-DscReplayEvent -Event $record -Accounts @{ SqlInstall = 'S-1-5-21-555' }
            $result.RegistryKeyDeleted | Should-Be $Deleted
            $result.Account | Should-Be 'SqlInstall'
            $result.RelatedActivityId | Should-Be $record.RelatedActivityId
            $json = $result | ConvertTo-Json
            ($json -match 'PRIVATE|S-1-5-21-555') | Should-BeFalse
        }
    }
}

Describe 'Wait-DscReplayStep' {
    Context 'When the replay runs before <Operation>' -ForEach @(
        @{ Operation = 'Get' }
        @{ Operation = 'Test' }
    ) {
        BeforeAll {
            Mock -CommandName Start-Sleep
        }

        It 'Should sleep once for <_> seconds' -ForEach @(1, 3, 5, 15) {
            $env:DSC_REPLAY_DELAY_SECONDS = $_
            Wait-DscReplayStep -ConfigurationName 'Test' -Before $Operation -PreviousEnd ([System.DateTime]::UtcNow)
            Should-Invoke -CommandName Start-Sleep -Times 1 -Exactly -Scope It -ParameterFilter {
                $Seconds -eq [System.Int32] $env:DSC_REPLAY_DELAY_SECONDS
            }
        }

        It 'Should skip sleep for the control or outside the replay' -ForEach @('0', '', 'invalid') {
            $env:DSC_REPLAY_DELAY_SECONDS = $_
            Wait-DscReplayStep -ConfigurationName 'Test' -Before $Operation -PreviousEnd $null
            Should-NotInvoke -CommandName Start-Sleep -Scope It
        }
    }
}

Describe 'Save-DscReplayMedia' {
    BeforeAll {
        $uri = 'https://example.invalid/SSRS.exe'
        Mock -CommandName Start-Sleep
    }

    Context 'When the first download succeeds' {
        BeforeAll {
            Mock -CommandName Invoke-WebRequest -MockWith {
                Set-Content -LiteralPath $OutFile -Value 'complete'
            }
        }

        It 'Should save the installer without a delay' {
            $path = Join-Path -Path $TestDrive -ChildPath 'First.exe'
            Save-DscReplayMedia -Uri $uri -Path $path

            Get-Content -LiteralPath $path | Should-Be 'complete'
            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Start-Sleep -Scope It
        }
    }

    Context 'When a connection reset interrupts the download' {
        BeforeAll {
            $mockAttempts = [System.Collections.Generic.List[System.String]]::new()
            Mock -CommandName Invoke-WebRequest -MockWith {
                $mockAttempts.Add($OutFile)
                if ($mockAttempts.Count -eq 1)
                {
                    Set-Content -LiteralPath $OutFile -Value 'partial'
                    throw [System.IO.IOException]::new('Connection reset')
                }

                Set-Content -LiteralPath $OutFile -Value 'complete'
            }
        }

        It 'Should publish only the completed installer and remove the partial file' {
            $path = Join-Path -Path $TestDrive -ChildPath 'SSRS.exe'
            Save-DscReplayMedia -Uri $uri -Path $path

            Get-Content -LiteralPath $path | Should-Be 'complete'
            Test-Path -LiteralPath $mockAttempts[0] | Should-BeFalse
            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Seconds -eq 5 }
        }
    }

    Context 'When each connection fails' {
        BeforeAll {
            Mock -CommandName Invoke-WebRequest -MockWith {
                Set-Content -LiteralPath $OutFile -Value 'partial'
                throw [System.Net.WebException]::new('Connection lost')
            }
        }

        It 'Should propagate the third failure and clean up all downloads' {
            $path = Join-Path -Path $TestDrive -ChildPath 'Failed.exe'
            { Save-DscReplayMedia -Uri $uri -Path $path } | Should-Throw -ExceptionMessage '*Connection lost*'

            Test-Path -Path "$path*" | Should-BeFalse
            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Times 3 -Scope It
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 2 -Scope It
        }
    }

    Context 'When access to the destination is denied' {
        BeforeAll {
            Mock -CommandName Invoke-WebRequest -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }
        }

        It 'Should propagate the error immediately' {
            $path = Join-Path -Path $TestDrive -ChildPath 'Denied.exe'
            { Save-DscReplayMedia -Uri $uri -Path $path } | Should-Throw -ExceptionMessage '*Access denied*'

            Should-Invoke -CommandName Invoke-WebRequest -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Start-Sleep -Scope It
        }
    }
}
