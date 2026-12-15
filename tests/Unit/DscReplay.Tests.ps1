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

Describe 'Wait-DscReplayTest' {
    Context 'When the replay sets the delay' {
        BeforeAll {
            Mock -CommandName Start-Sleep
        }

        It 'Should sleep once for <_> seconds' -ForEach @(1, 3, 5, 15) {
            $env:DSC_REPLAY_DELAY_SECONDS = $_
            Wait-DscReplayTest -ConfigurationName 'Test' -GetEnded ([System.DateTime]::UtcNow)
            Should-Invoke -CommandName Start-Sleep -Times 1 -Exactly -Scope It -ParameterFilter {
                $Seconds -eq [System.Int32] $env:DSC_REPLAY_DELAY_SECONDS
            }
        }

        It 'Should skip sleep for the control or outside the replay' -ForEach @('0', '', 'invalid') {
            $env:DSC_REPLAY_DELAY_SECONDS = $_
            Wait-DscReplayTest -ConfigurationName 'Test'
            Should-NotInvoke -CommandName Start-Sleep -Scope It
        }
    }
}
