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

            foreach ($item in $items)
            {
                $item.Refresh()
                $access = 'Private'

                foreach ($principal in $item.EnumPrincipals().Rows)
                {
                    if ($principal.PrincipalID -eq 0)
                    {
                        $access = 'Public'

                        if ($principal.IsDefault)
                        {
                            $access = 'Default'
                        }
                    }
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
