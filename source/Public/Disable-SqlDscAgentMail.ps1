<#
    .SYNOPSIS
        Disable Database Mail for SQL Server Agent.

    .DESCRIPTION
        Clear the SQL Server Agent profile without deleting the profile itself.
        Restart SQL Server Agent to use the new settings.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER Force
        Suppress confirmation unless you specify -Confirm. WhatIf still applies.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Disable-SqlDscAgentMail -ServerObject $server -Force

        Stop SQL Server Agent from using Database Mail.
#>
function Disable-SqlDscAgentMail
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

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
            $agent = Get-SqlDscAgentMail -ServerObject $ServerObject -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        $descriptionMessage = $script:localizedData.Disable_SqlDscAgentMail_ShouldProcessDescription -f $ServerObject.Name
        $confirmationMessage = $script:localizedData.Disable_SqlDscAgentMail_ShouldProcessConfirmation -f $ServerObject.Name
        $captionMessage = $script:localizedData.Disable_SqlDscAgentMail_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $agent.AgentMailType = 'SqlAgentMail'
                $agent.DatabaseMailProfile = ''
                $agent.Alter()
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
