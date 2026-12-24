<#
    .SYNOPSIS
        Get server audit.

    .DESCRIPTION
        This command gets a server audit from a SQL Server Database Engine instance.

        If the named audit is missing, the command reports a non-terminating
        error and emits zero objects. Use -ErrorAction SilentlyContinue when absence is
        expected. A failed lookup still terminates the command.

    .PARAMETER ServerObject
        Specifies current server connection object.

    .PARAMETER Name
        Specifies the name of the server audit to get.

    .PARAMETER Refresh
        Refreshes the audit collection before the lookup. Use this after a
        change through another connection.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Get-SqlDscAudit -Name 'MyFileAudit'

        Get the audit named **MyFileAudit**.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Accepts a SQL Server server object via the pipeline.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Audit[]`

        Returns an array of SMO Audit objects from the target SQL Server instance.
#>
function Get-SqlDscAudit
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [OutputType([Microsoft.SqlServer.Management.Smo.Audit[]])]
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter()]
        [System.String]
        $Name,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Refresh
    )

    process
    {
        if ($Refresh.IsPresent)
        {
            # Make sure the audits are up-to-date to get any newly created audits.
            try
            {
                $ServerObject.Audits.Refresh()
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }
        }

        $auditObject = @()

        if ($PSBoundParameters.ContainsKey('Name'))
        {
            try
            {
                $auditObject = $ServerObject.Audits[$Name]
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            if (-not $auditObject)
            {
                $missingAuditMessage = $script:localizedData.Audit_Missing -f $Name

                $writeErrorParameters = @{
                    Message      = $missingAuditMessage
                    Category     = 'ObjectNotFound'
                    ErrorId      = 'GSDA0001' # cspell: disable-line
                    TargetObject = $Name
                }

                Write-Error @writeErrorParameters
                return
            }
        }
        else
        {
            $auditObject = $ServerObject.Audits
        }

        return [Microsoft.SqlServer.Management.Smo.Audit[]] $auditObject
    }
}
