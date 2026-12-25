<#
    .SYNOPSIS
        Get a server audit specification.

    .DESCRIPTION
        Read current specifications from a SQL Server instance. A missing
        name returns no object. If a specification cannot be read, the
        command reports the error and continues with the next specification.
        Use -ErrorAction Stop to stop the pipeline on a failed read.

    .PARAMETER ServerObject
        Supply the connection from `Connect-SqlDscDatabaseEngine`.

    .PARAMETER Name
        Specify a name or omit it to list all server audit specifications.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Pipe one or more SQL Server connections to this command.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.ServerAuditSpecification`

        Returns one SMO object for each match. Its ActionGroups property
        contains the current group names.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Get-SqlDscAuditSpecification -ServerObject $server

        List the specifications on the instance.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $specification = Get-SqlDscAuditSpecification -ServerObject $server -Name 'Logins'
        $specification.ActionGroups

        List the action groups for Logins.
#>
function Get-SqlDscAuditSpecification
{
    [CmdletBinding()]
    [OutputType([Microsoft.SqlServer.Management.Smo.ServerAuditSpecification])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Name
    )

    process
    {
        try
        {
            $collection = $ServerObject.ServerAuditSpecifications
            $collection.Refresh()

            if ($PSBoundParameters.ContainsKey('Name'))
            {
                $items = $collection.get_Item($Name)
            }
            else
            {
                $items = @($collection)
            }
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        foreach ($specification in $items)
        {
            try
            {
                # The specification caches its action groups separately.
                $specification.Refresh()
                $groups = [System.String[]] @(
                    $specification.EnumAuditSpecificationDetails() |
                        ForEach-Object -Process { $_.Action.ToString() } -ErrorAction 'Stop'
                )

                $specification | Add-Member -NotePropertyName ActionGroups -NotePropertyValue $groups -Force -PassThru -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                continue
            }
        }
    }
}
