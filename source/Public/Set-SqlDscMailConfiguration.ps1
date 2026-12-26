<#
    .SYNOPSIS
        Set the Database Mail logging level.

    .DESCRIPTION
        Set logging for all Database Mail profiles on the SQL Server instance.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER LoggingLevel
        Choose Normal for errors, Extended for errors, warnings and information, or Verbose for all messages.

    .PARAMETER Force
        Suppress confirmation unless you specify -Confirm. WhatIf still applies.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscMailConfiguration -ServerObject $server -LoggingLevel Extended -Force

        Log errors, warnings and information.
#>
function Set-SqlDscMailConfiguration
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(Mandatory = $true)]
        [ValidateSet('Normal', 'Extended', 'Verbose')]
        [System.String]
        $LoggingLevel,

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
        $descriptionMessage = $script:localizedData.Set_SqlDscMailConfiguration_ShouldProcessDescription -f $LoggingLevel, $ServerObject.Name
        $confirmationMessage = $script:localizedData.Set_SqlDscMailConfiguration_ShouldProcessConfirmation -f $LoggingLevel, $ServerObject.Name
        $captionMessage = $script:localizedData.Set_SqlDscMailConfiguration_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $levels = @{
                    Normal   = 1
                    Extended = 2
                    Verbose  = 3
                }

                $values = $ServerObject.Mail.ConfigurationValues
                $values.Refresh()
                $setting = $values.get_Item('LoggingLevel')
                $setting.Value = $levels[$LoggingLevel]
                $setting.Alter()
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
