BeforeAll {
    $integrationPath = Join-Path $PSScriptRoot '../../Integration/Resources/DSC_SqlReplication.Integration.Tests.ps1'
    $tokens = $null
    $parseErrors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($integrationPath, [ref] $tokens, [ref] $parseErrors)
    if ($parseErrors.Count -gt 0) { throw $parseErrors[0] }
    $helper = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Invoke-SqlReplicationDscConfiguration' }, $true)
    if ($null -eq $helper) { throw 'Replication integration retry helper not found.' }
    . ([scriptblock]::Create($helper.Extent.Text))

    # External DSC boundaries only: no MOF compilation, SQL or LCM changes in unit tests.
    function Start-DscConfiguration {
        [CmdletBinding()]
        param($Path, $ComputerName, [switch] $Wait, [switch] $Force)
    }
    function Wait-ForIdleLcm {}
}

Describe 'SqlReplication integration startup retry' {
    BeforeEach {
        $script:attemptCount = 0
        $parameters = @{ Path = $TestDrive; ComputerName = 'localhost'; Wait = $true; Force = $true; ErrorAction = 'Continue' }
        Mock -CommandName Start-DscConfiguration
        Mock -CommandName Wait-ForIdleLcm
        Mock -CommandName Start-Sleep
    }

    It 'Should apply once with terminating errors and preserve caller parameters' {
        Invoke-SqlReplicationDscConfiguration -Parameters $parameters
        Should-Invoke -CommandName Start-DscConfiguration -Exactly -Times 1 -ParameterFilter {
            $Path -eq $TestDrive -and $ComputerName -eq 'localhost' -and $Wait -and $Force -and $ErrorAction -eq 'Stop'
        }
        $parameters.ErrorAction | Should-Be 'Continue'
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
    }

    It 'Should retry the observed Agent-startup failure and stop after success' {
        Mock -CommandName Start-DscConfiguration -MockWith {
            $script:attemptCount++
            if ($script:attemptCount -eq 1) { throw 'Cannot perform this operation while SQLServerAgent is starting. Try again later.' }
        }
        Invoke-SqlReplicationDscConfiguration -Parameters $parameters
        Should-Invoke -CommandName Start-DscConfiguration -Exactly -Times 2
        Should-Invoke -CommandName Wait-ForIdleLcm -Exactly -Times 1
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -ParameterFilter { $Seconds -eq 5 }
    }

    It 'Should fail after three startup failures without sleeping after the last attempt' {
        Mock -CommandName Start-DscConfiguration -MockWith { throw 'SQLServerAgent is starting' }
        { Invoke-SqlReplicationDscConfiguration -Parameters $parameters } | Should-Throw -ExceptionMessage '*SQLServerAgent is starting*'
        Should-Invoke -CommandName Start-DscConfiguration -Exactly -Times 3
        Should-Invoke -CommandName Wait-ForIdleLcm -Exactly -Times 2
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 2
    }

    It 'Should propagate unrelated errors immediately' {
        Mock -CommandName Start-DscConfiguration -MockWith { throw 'Access denied' }
        { Invoke-SqlReplicationDscConfiguration -Parameters $parameters } | Should-Throw -ExceptionMessage '*Access denied*'
        Should-Invoke -CommandName Start-DscConfiguration -Exactly -Times 1
        Should-Invoke -CommandName Wait-ForIdleLcm -Exactly -Times 0
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
    }
}
