<#
    .SYNOPSIS
        Validates that each *-TargetResource calls Import-SqlDscPreferredModule.

    .DESCRIPTION
        Every *-TargetResource function should include a call to Import-SqlDscPreferredModule
        so that SMO assemblies are loaded into the PowerShell session.

    .EXAMPLE
        Measure-CommandsNeededToLoadSMO -FunctionAst $ScriptBlockAst

    .INPUTS
        [System.Management.Automation.Language.CommandAst]

    .OUTPUTS
        [Microsoft.Windows.Powershell.ScriptAnalyzer.Generic.DiagnosticRecord[]]

   .NOTES
        None.
#>
function Measure-CommandsNeededToLoadSMO
{
    [CmdletBinding()]
    [OutputType([Microsoft.Windows.Powershell.ScriptAnalyzer.Generic.DiagnosticRecord[]])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.Language.FunctionDefinitionAst]
        $FunctionAst
    )

    $applyRuleToFunction = @(
        'Get-TargetResource',
        'Test-TargetResource',
        'Set-TargetResource'
    )

    try
    {
        if ($FunctionAst.Name -in $applyRuleToFunction)
        {
            $diagnosticRecordType = [Microsoft.Windows.PowerShell.ScriptAnalyzer.Generic.DiagnosticRecord]
            $diagnosticRecord = @{
                Message  = ''
                Extent   = $null
                RuleName = $null
                Severity = 'Warning'
            }

            $diagnosticRecord['Extent'] = $FunctionAst.Extent
            $diagnosticRecord['RuleName'] = $PSCmdlet.MyInvocation.InvocationName

            $astFilter = {
                $args[0] -is [System.Management.Automation.Language.CommandAst] `
                -and (
                    $args[0].CommandElements.Value -eq 'Import-SqlDscPreferredModule' `
                    -or $args[0].CommandElements.Value -eq 'Connect-SQL'
                )
            }

            # Find all command calls of Import-SqlDscPreferredModule in the function.
            $commandAsts = $FunctionAst.FindAll($astFilter, $true)

            # If no calls was found then an error record should be returned.
            if (-not $commandAsts)
            {
                $diagnosticRecord['Message'] = 'The function is not calling Import-SqlDscPreferredModule or Connect-SQL. If it is meant not to, then suppress the rule ''SqlServerDsc.AnalyzerRules\Measure-CommandsNeededToLoadSMO'' with a justification. See https://github.com/PowerShell/PSScriptAnalyzer#suppressing-rules for more information.'
                $diagnosticRecord -as $diagnosticRecordType
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($PSItem)
    }
}

<#
    .SYNOPSIS
        Detects bare rethrows in public commands and private functions.

    .DESCRIPTION
        A bare rethrow can stop the calling script. Report the throw statement
        so the function can stop its pipeline and let the caller handle the error.

    .PARAMETER ThrowStatementAst
        The throw statement that PSScriptAnalyzer passes to the rule.

    .EXAMPLE
        Measure-BareRethrow -ThrowStatementAst $throwStatement

        Checks the function that contains the throw statement.

    .INPUTS
        None.

    .OUTPUTS
        Microsoft.Windows.PowerShell.ScriptAnalyzer.Generic.DiagnosticRecord

        Returns a diagnostic for a bare rethrow in a function.
#>
function Measure-BareRethrow
{
    [CmdletBinding()]
    [OutputType([Microsoft.Windows.PowerShell.ScriptAnalyzer.Generic.DiagnosticRecord])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.Language.ThrowStatementAst]
        $ThrowStatementAst
    )

    if ($ThrowStatementAst.Pipeline)
    {
        return
    }

    # Also check the built module and in-memory script definitions.
    $file = $ThrowStatementAst.Extent.File -replace '\\', '/'
    if ($file -and $file -notmatch '(^|/)(source/(Public|Private)/.+\.ps1|SqlServerDsc\.psm1)$')
    {
        return
    }

    $parent = $ThrowStatementAst.Parent
    while ($parent -and $parent -isnot [System.Management.Automation.Language.FunctionDefinitionAst])
    {
        $parent = $parent.Parent
    }

    # Class methods can rethrow localized errors.
    if (-not $parent -or $parent.Parent -is [System.Management.Automation.Language.FunctionMemberAst])
    {
        return
    }

    return [Microsoft.Windows.PowerShell.ScriptAnalyzer.Generic.DiagnosticRecord] @{
        Message  = 'Use $PSCmdlet.ThrowTerminatingError($_) in catch to stop the pipeline and let the caller decide whether to continue.'
        Extent   = $ThrowStatementAst.Extent
        RuleName = $PSCmdlet.MyInvocation.InvocationName
        Severity = 'Warning'
    }
}

Export-ModuleMember -Function 'Measure-*'
