[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeDiscovery {
    if (-not (Get-Module -Name DscResource.Test -ListAvailable))
    {
        & "$PSScriptRoot/../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
    }

    Import-Module DscResource.Test -ErrorAction 'Stop'
    Import-Module (Join-Path $PSScriptRoot '../TestHelpers/IntegrationMediaDownload.psm1') -Force -ErrorAction 'Stop'
}

Describe 'Save-SqlIntegrationMediaFile' {
    BeforeAll {
        $script:previousCI = $env:SqlServerDscCI
        $env:SqlServerDscCI = $true
        $PSDefaultParameterValues['InModuleScope:ModuleName'] = 'IntegrationMediaDownload'
        $PSDefaultParameterValues['Mock:ModuleName'] = 'IntegrationMediaDownload'
        $PSDefaultParameterValues['Should-Invoke:ModuleName'] = 'IntegrationMediaDownload'
        $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = 'IntegrationMediaDownload'

        $script:mockState = InModuleScope -ScriptBlock {
            $script:mockState = @{}
            $script:mockState
        }

        Mock Start-Sleep
        Mock Open-SqlIntegrationMediaResponse {
            if ($script:mockState.Failures -gt 0)
            {
                $script:mockState.Failures--
                throw $script:mockState.Error
            }

            $response = [pscustomobject] @{ ContentLength = 8; Empty = $script:mockState.Empty }
            if ($response.Empty) { $response.ContentLength = 0 }
            if ($script:mockState.TruncatedResponses -gt 0)
            {
                $script:mockState.TruncatedResponses--
                $response.ContentLength = 1048576
            }

            $response | Add-Member -MemberType ScriptMethod -Name GetResponseStream -Value {
                if ($this.Empty) { [System.IO.MemoryStream]::new() }
                else { [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('complete')) }
            }
            $response | Add-Member -MemberType ScriptMethod -Name Dispose -Value { $null = 1 }
            return $response
        }
    }

    BeforeEach {
        InModuleScope -Parameters @{ Destination = (Join-Path $TestDrive ([System.IO.Path]::GetRandomFileName())) } -ScriptBlock {
            $script:failedMedia.Clear()
            $script:mockState.Destination = $Destination
            $script:mockState.Failures = 0
            $script:mockState.TruncatedResponses = 0
            $script:mockState.Empty = $false
            $script:mockState.Error = [System.Net.WebException]::new(
                'Connection closed', $null, [System.Net.WebExceptionStatus]::ReceiveFailure, $null)
        }
    }

    AfterAll {
        $env:SqlServerDscCI = $script:previousCI
        $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
        $PSDefaultParameterValues.Remove('Mock:ModuleName')
        $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
        $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')
    }

    Context 'When prerequisite media is unavailable' {
        It 'Should record only the failed <MediaType> dependency' -ForEach @(
            @{ MediaType = 'SqlServer'; OtherType = 'ReportingServices'; Extension = '.iso' }
            @{ MediaType = 'ReportingServices'; OtherType = 'SqlServer'; Extension = '.exe' }
        ) {
            InModuleScope -Parameters @{ MediaType = $MediaType; OtherType = $OtherType; Extension = $Extension } -ScriptBlock {
                $script:mockState.Destination += $Extension
                $script:mockState.Failures = 3
                Set-StrictMode -Version 1.0
                { Save-SqlIntegrationMediaFile -Uri 'https://example.test/media' -DestinationPath $script:mockState.Destination } | Should-Throw

                Test-SqlIntegrationMediaFailure -MediaType $MediaType | Should-BeTrue
                Test-SqlIntegrationMediaFailure -MediaType $OtherType | Should-BeFalse
                Test-SqlIntegrationMediaFailure -MediaType @($MediaType, $OtherType) | Should-BeTrue
            }
        }

        It 'Should clear a failed dependency after a later successful download' {
            InModuleScope -ScriptBlock {
                $script:mockState.Destination += '.iso'
                $script:mockState.Failures = 3
                Set-StrictMode -Version 1.0
                { Save-SqlIntegrationMediaFile -Uri 'https://example.test/media.iso' -DestinationPath $script:mockState.Destination } | Should-Throw

                $null = Save-SqlIntegrationMediaFile -Uri 'https://example.test/media.iso' -DestinationPath $script:mockState.Destination

                Test-SqlIntegrationMediaFailure -MediaType 'SqlServer' | Should-BeFalse
            }
        }

        It 'Should keep a recovered transient transfer available to dependent tests' {
            InModuleScope -ScriptBlock {
                $script:mockState.Destination += '.iso'
                $script:mockState.Failures = 1
                Set-StrictMode -Version 1.0
                $null = Save-SqlIntegrationMediaFile -Uri 'https://example.test/media.iso' -DestinationPath $script:mockState.Destination

                Test-SqlIntegrationMediaFailure -MediaType 'SqlServer' | Should-BeFalse
            }
        }
    }

    It 'Should publish a completed download without waiting' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $result = Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination

            $result | Should-HaveType ([System.IO.FileInfo])
            $result.FullName | Should-Be $script:mockState.Destination
            Get-Content -LiteralPath $script:mockState.Destination | Should-Be 'complete'
            @(Get-ChildItem -Path ($script:mockState.Destination + '.*.partial')).Count | Should-Be 0
            Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
        }
    }

    It 'Should recover from a connection reset with one retry' {
        InModuleScope -ScriptBlock {
            $script:mockState.Failures = 1
            Set-StrictMode -Version 1.0
            $null = Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination

            Get-Content -LiteralPath $script:mockState.Destination | Should-Be 'complete'
            Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Seconds -eq 5 }
        }
    }

    It 'Should recover from a nested socket reset' {
        InModuleScope -ScriptBlock {
            $script:mockState.Failures = 1
            $script:mockState.Error = [System.IO.IOException]::new('Read failed', [System.Net.Sockets.SocketException]::new(10054))
            Set-StrictMode -Version 1.0
            $null = Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination

            Get-Content -LiteralPath $script:mockState.Destination | Should-Be 'complete'
            Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 2 -Scope It
        }
    }

    It 'Should retry a successful response whose file is shorter than Content-Length' {
        InModuleScope -ScriptBlock {
            $script:mockState.TruncatedResponses = 1
            Set-StrictMode -Version 1.0
            $null = Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination

            Get-Content -LiteralPath $script:mockState.Destination | Should-Be 'complete'
            Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 2 -Scope It
        }
    }

    It 'Should stop after three failures and remove partial downloads' {
        InModuleScope -ScriptBlock {
            $script:mockState.Failures = 3
            $previousPreference = $ProgressPreference
            Set-StrictMode -Version 1.0
            { Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination } |
                Should-Throw -ExceptionType ([System.Net.WebException])

            $ProgressPreference | Should-Be $previousPreference
            Test-Path -LiteralPath $script:mockState.Destination | Should-BeFalse
            @(Get-ChildItem -Path ($script:mockState.Destination + '.*.partial')).Count | Should-Be 0
            Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 3 -Scope It
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Seconds -eq 5 }
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Seconds -eq 10 }
        }
    }

    It 'Should retry transient HTTP status <_>' -ForEach @(408, 429, 500, 502, 503, 504) {
        InModuleScope -Parameters @{ StatusCode = $_ } -ScriptBlock {
            $script:mockState.Failures = 1
            $script:mockState.Error = [System.Exception]::new('HTTP failure')
            $script:mockState.Error | Add-Member -MemberType NoteProperty -Name Response -Value ([pscustomobject] @{ StatusCode = $StatusCode })
            Set-StrictMode -Version 1.0
            $null = Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination

            Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 2 -Scope It
        }
    }

    It 'Should fail immediately for permanent HTTP status <_>' -ForEach @(400, 401, 403, 404) {
        InModuleScope -Parameters @{ StatusCode = $_ } -ScriptBlock {
            $script:mockState.Failures = 3
            $script:mockState.Error = [System.Exception]::new('HTTP failure')
            $script:mockState.Error | Add-Member -MemberType NoteProperty -Name Response -Value ([pscustomobject] @{ StatusCode = $StatusCode })
            Set-StrictMode -Version 1.0
            { Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination } | Should-Throw

            Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
        }
    }

    It 'Should preserve an existing installer after an unclassified failure' {
        InModuleScope -ScriptBlock {
            Set-Content -LiteralPath $script:mockState.Destination -Value 'previous'
            $script:mockState.Failures = 3
            $script:mockState.Error = [System.UnauthorizedAccessException]::new('Access denied')
            Set-StrictMode -Version 1.0
            { Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination } |
                Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            Get-Content -LiteralPath $script:mockState.Destination | Should-Be 'previous'
            @(Get-ChildItem -Path ($script:mockState.Destination + '.*.partial')).Count | Should-Be 0
            Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
        }
    }

    It 'Should honor a bounded Retry-After delay' {
        InModuleScope -ScriptBlock {
            $script:mockState.Failures = 1
            $script:mockState.Error = [System.Exception]::new('Throttled')
            $script:mockState.Error | Add-Member -MemberType NoteProperty -Name Response -Value (
                [pscustomobject] @{ StatusCode = 429; Headers = @{ 'Retry-After' = '8' } })
            Set-StrictMode -Version 1.0
            $null = Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination

            Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Seconds -eq 8 }
            Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 2 -Scope It
        }
    }

    It 'Should reject an empty media response without publishing a file' {
        InModuleScope -ScriptBlock {
            $script:mockState.Empty = $true
            Set-StrictMode -Version 1.0
            { Save-SqlIntegrationMediaFile -Uri 'https://example.test/media.iso' -DestinationPath $script:mockState.Destination } |
                Should-Throw -ExceptionType ([System.IO.InvalidDataException])

            Test-Path -LiteralPath $script:mockState.Destination | Should-BeFalse
            @(Get-ChildItem -Path ($script:mockState.Destination + '.*.partial')).Count | Should-Be 0
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
        }
    }

    It 'Should honor a Retry-After HTTP date' {
        InModuleScope -ScriptBlock {
            $script:mockState.Failures = 1
            $script:mockState.Error = [System.Exception]::new('Unavailable')
            $script:mockState.Error | Add-Member -MemberType NoteProperty -Name Response -Value (
                [pscustomobject] @{ StatusCode = 503; Headers = @{
                    'Retry-After' = [System.DateTimeOffset]::UtcNow.AddSeconds(30).ToString('r')
                } })
            Set-StrictMode -Version 1.0
            $null = Save-SqlIntegrationMediaFile -Uri 'https://example.test/media.iso' -DestinationPath $script:mockState.Destination

            Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Seconds -gt 5 -and $Seconds -le 30 }
        }
    }

    It 'Should fail without an early retry if the server delay exceeds the cap' {
        InModuleScope -ScriptBlock {
            $script:mockState.Failures = 1
            $script:mockState.Error = [System.Exception]::new('Throttled')
            $script:mockState.Error | Add-Member -MemberType NoteProperty -Name Response -Value (
                [pscustomobject] @{ StatusCode = 429; Headers = @{ 'Retry-After' = '120' } })
            Set-StrictMode -Version 1.0
            { Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination } | Should-Throw

            Test-Path -LiteralPath $script:mockState.Destination | Should-BeFalse
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
            Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 1 -Scope It
        }
    }

    It 'Should use the standard delay for a malformed Retry-After header' {
        InModuleScope -ScriptBlock {
            $script:mockState.Failures = 1
            $script:mockState.Error = [System.Exception]::new('Unavailable')
            $script:mockState.Error | Add-Member -MemberType NoteProperty -Name Response -Value (
                [pscustomobject] @{ StatusCode = 503; Headers = @{ 'Retry-After' = 'invalid' } })
            Set-StrictMode -Version 1.0
            $null = Save-SqlIntegrationMediaFile -Uri 'https://example.test/installer.exe' -DestinationPath $script:mockState.Destination

            Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Seconds -eq 5 }
        }
    }
}
