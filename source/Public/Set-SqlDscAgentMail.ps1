<#
    .SYNOPSIS
        Select a Database Mail profile for SQL Server Agent.

    .DESCRIPTION
        Enable Database Mail for SQL Server Agent and select an existing profile.
        Restart SQL Server Agent to use the new settings.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER ProfileName
        Specify the Database Mail profile name.

    .PARAMETER Force
        Suppress confirmation unless you specify -Confirm. WhatIf still applies.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscAgentMail -ServerObject $server -ProfileName Operations -Force

        Select Operations for SQL Server Agent.
#>
function Set-SqlDscAgentMail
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
        $ProfileName,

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
            $mailProfile = Get-SqlDscMailProfile -ServerObject $ServerObject -Name $ProfileName -ErrorAction 'Stop'
            $agent = Get-SqlDscAgentMail -ServerObject $ServerObject -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($null -eq $mailProfile)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.Set_SqlDscAgentMail_MissingProfile -f $ProfileName)
                ErrorId       = 'SSDAM0001'
                ErrorCategory = 'ObjectNotFound'
                TargetObject  = $ProfileName
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        $descriptionMessage = $script:localizedData.Set_SqlDscAgentMail_ShouldProcessDescription -f $ProfileName, $ServerObject.Name
        $confirmationMessage = $script:localizedData.Set_SqlDscAgentMail_ShouldProcessConfirmation -f $ProfileName, $ServerObject.Name
        $captionMessage = $script:localizedData.Set_SqlDscAgentMail_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $agent.AgentMailType = 'DatabaseMail'
                $agent.DatabaseMailProfile = $mailProfile.Name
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
