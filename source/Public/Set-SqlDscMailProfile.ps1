<#
    .SYNOPSIS
        Update a Database Mail profile.

    .DESCRIPTION
        Change the description or access for public. Private grants stay intact.
        Only one profile can be the public default on the SQL Server instance.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER Name
        Specify the existing profile name.

    .PARAMETER Description
        Specify the description. Use an empty string to clear it.

    .PARAMETER PublicAccess
        Specify Private to remove public access, Public to grant access, or
        Default to make this the public default. Omit it to preserve access.

    .PARAMETER Force
        Suppress confirmation unless you specify -Confirm. WhatIf still applies.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscMailProfile -ServerObject $server -Name Operations -PublicAccess Default -Force

        Make Operations the public default.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscMailProfile -ServerObject $server -Name Operations -Description 'Alerts' -Force

        Change only the description.
#>
function Set-SqlDscMailProfile
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Name,

        [Parameter()]
        [AllowEmptyString()]
        [System.String]
        $Description,

        [Parameter()]
        [ValidateSet('Private', 'Public', 'Default')]
        [System.String]
        $PublicAccess,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    begin
    {
        if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
        {
            $ConfirmPreference = 'None'
        }
    }

    process
    {
        try
        {
            $item = Get-SqlDscMailProfile -ServerObject $ServerObject -Name $Name -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($null -eq $item)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.Set_SqlDscMailProfile_MissingProfile -f $Name)
                ErrorId       = 'SSDMP0001'
                ErrorCategory = 'ObjectNotFound'
                TargetObject  = $Name
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        $descriptionMessage = $script:localizedData.Set_SqlDscMailProfile_ShouldProcessDescription -f $Name, $ServerObject.Name
        $confirmationMessage = $script:localizedData.Set_SqlDscMailProfile_ShouldProcessConfirmation -f $Name, $ServerObject.Name
        $captionMessage = $script:localizedData.Set_SqlDscMailProfile_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                if ($PSBoundParameters.ContainsKey('Description'))
                {
                    $item.Description = $Description
                    $item.Alter()
                }

                if ($PublicAccess -and $PublicAccess -ne $item.PublicAccess)
                {
                    if ($PublicAccess -eq 'Private')
                    {
                        $item.RemovePrincipal('public')
                    }
                    elseif ($item.PublicAccess -eq 'Private')
                    {
                        $item.AddPrincipal('public', ($PublicAccess -eq 'Default'))
                    }
                    else
                    {
                        # SMO cannot change a principal's default without removing the grant.
                        $query = 'EXEC dbo.sysmail_update_principalprofile_sp @principal_id=0, @profile_id={0}, @is_default={1}' -f @(
                            [System.Int32] $item.ID
                            [System.Int32] ($PublicAccess -eq 'Default')
                        )

                        Invoke-SqlDscQuery -ServerObject $ServerObject -DatabaseName 'msdb' -Query $query -Confirm:$false -ErrorAction 'Stop'
                    }
                }
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
