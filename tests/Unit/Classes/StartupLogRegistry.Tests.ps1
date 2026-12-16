[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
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
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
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
    $script:moduleName = 'SqlServerDsc'

    $script:previousSqlServerDscCI = $env:SqlServerDscCI
    $env:SqlServerDscCI = $true

    Import-Module -Name $script:moduleName -ErrorAction 'Stop'

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:moduleName
}

AfterAll {
    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')

    $env:SqlServerDscCI = $script:previousSqlServerDscCI
}

Describe 'StartupLogRegistry' -Tag 'StartupLogRegistry' {
    Context 'When loading the registry API' {
        It 'Should expose the Unicode registry query' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $native = [StartupLogRegistry]::GetNativeMethods()

                $native.GetMethod('RegQueryValueExW') | Should-BeTruthy
            }
        }
    }

    Context 'When reading the raw bytes of the startup log argument' {
        BeforeAll {
            $registryType = InModuleScope -ScriptBlock { [StartupLogRegistry] }
            $mockArgument = '-l' + ('a' * 75) + '.ldf'
            $mockBytes = [System.Text.Encoding]::Unicode.GetBytes($mockArgument + [System.Char] 0)
        }

        It 'Should recognize the terminator at the end of the actual value' {
            $result = $registryType::Inspect('SQLArg5', 1, $mockBytes, 164)

            $result.Name | Should-Be 'SQLArg5'
            $result.Value | Should-BeString -CaseSensitive $mockArgument
            $result.Terminated | Should-BeTrue
        }

        It 'Should ignore zero bytes beyond the returned length' {
            $result = $registryType::Inspect('SQLArg5', 1, $mockBytes, 162)

            $result.Value | Should-BeString -CaseSensitive $mockArgument
            $result.Terminated | Should-BeFalse
        }

        It 'Should preserve non-ASCII UTF-16 code units' {
            $argument = '-l' + [System.Char] 0x00C5 + [System.Char] 0x6771 + '.ldf'
            $bytes = [System.Text.Encoding]::Unicode.GetBytes($argument)

            $result = $registryType::Inspect('SQLArg1', 1, $bytes, $bytes.Length)

            $result.Value | Should-BeString -CaseSensitive $argument
            $result.Terminated | Should-BeFalse
        }

        It 'Should ignore other argument types and invalid lengths' {
            $other = [System.Text.Encoding]::Unicode.GetBytes('-eERRORLOG')
            $registryType::Inspect('SQLArg0', 1, $other, $other.Length) | Should-BeNull
            $registryType::Inspect('SQLArg2', 3, $mockBytes, 164) | Should-BeNull
            $registryType::Inspect('SQLArg2', 1, $mockBytes, 163) | Should-BeNull
            $registryType::Inspect('SQLArg2', 1, $mockBytes, 166) | Should-BeNull
        }

        It 'Should reject an embedded null character' {
            $bytes = [System.Text.Encoding]::Unicode.GetBytes('-lfile' + [System.Char] 0 + '.ldf')
            { $registryType::Inspect('SQLArg2', 1, $bytes, $bytes.Length) } | Should-Throw
        }
    }
}
