<#
    .SYNOPSIS
        Get a Database Mail profile.

    .DESCRIPTION
        Read the current profiles. An unknown name returns no object.
        Use -ErrorAction Stop to stop on a failed read.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER Name
        Specify the Database Mail profile name. Omit it to list all profiles.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Mail.MailProfile`

        Returns each matching profile with its PublicAccess setting.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Get-SqlDscMailProfile -ServerObject $server

        List the profiles.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Get-SqlDscMailProfile -ServerObject $server -Name 'Operations'

        Get the Operations profile.
#>
function Get-SqlDscMailProfile
{
    [CmdletBinding()]
    [OutputType([Microsoft.SqlServer.Management.Smo.Mail.MailProfile])]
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
            $collection = $ServerObject.Mail.Profiles
            $collection.Refresh()

            if ($PSBoundParameters.ContainsKey('Name'))
            {
                $items = $collection.get_Item($Name)
            }
            else
            {
                $items = @($collection)
            }

            if (-not $items)
            {
                return
            }

            # EnumPrincipals() filters by profile name. Ask for the public role
            # explicitly so a private grant cannot determine public access.
            $query = "EXEC msdb.dbo.sysmail_help_principalprofile_sp @principal_name=N'public'"
            $result = $ServerObject.ConnectionContext.ExecuteWithResults($query)
            $publicAccess = @{}

            foreach ($grant in $result.Tables.get_Item(0).Rows)
            {
                $publicAccess[$grant.profile_id] = 'Public'

                if ($grant.is_default)
                {
                    $publicAccess[$grant.profile_id] = 'Default'
                }
            }

            foreach ($item in $items)
            {
                $item.Refresh()
                $access = 'Private'

                if ($publicAccess.ContainsKey($item.ID))
                {
                    $access = $publicAccess[$item.ID]
                }

                $item | Add-Member -NotePropertyName PublicAccess -NotePropertyValue $access -Force -PassThru -ErrorAction 'Stop'
            }
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }
    }
}
