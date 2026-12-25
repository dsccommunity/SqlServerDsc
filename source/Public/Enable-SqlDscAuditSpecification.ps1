<#
    .SYNOPSIS
        Enable a server audit specification.

    .DESCRIPTION
        Enable the specification without changing its action groups or
        the associated server audit. The audit must also be enabled to
        collect events.

    .PARAMETER ServerObject
        Supply the connection from `Connect-SqlDscDatabaseEngine`.

    .PARAMETER Name
        Specify the name of the server audit specification.

    .PARAMETER AuditSpecificationObject
        Supply a specification from `Get-SqlDscAuditSpecification`.

    .PARAMETER Force
        Suppress the confirmation prompt unless you specify `-Confirm`.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Pipe one or more SQL Server connections to this command.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.ServerAuditSpecification`

        Pipe one or more server audit specifications to this command.

    .OUTPUTS
        None.

    .NOTES
        ## Known issues

        Wait until the update to the audit and action groups finishes
        before you enable the specification. If you enable it too soon,
        the new audit can record events you wanted to exclude.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $server | Enable-SqlDscAuditSpecification -Name 'Logins'

        Enable the Logins specification on Finance.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $specification = Get-SqlDscAuditSpecification -ServerObject $server -Name 'Logins'
        $specification | Enable-SqlDscAuditSpecification -Force

        Enable the specified object without a confirmation prompt.
#>
function Enable-SqlDscAuditSpecification
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'The rule checks named arguments and cannot identify the server or specification supplied through the pipeline.')]
    [CmdletBinding(DefaultParameterSetName = 'ServerObject', SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType()]
    param
    (
        [Parameter(ParameterSetName = 'ServerObject', Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(ParameterSetName = 'ServerObject', Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Name,

        [Parameter(ParameterSetName = 'AuditSpecificationObject', Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]
        $AuditSpecificationObject,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    process
    {
        if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
        {
            $ConfirmPreference = 'None'
        }

        try
        {
            if ($PSCmdlet.ParameterSetName -eq 'ServerObject')
            {
                $specification = Get-SqlDscAuditSpecification -ServerObject $ServerObject -Name $Name -ErrorAction 'Stop'
            }
            else
            {
                $specification = $AuditSpecificationObject
                $specification.Refresh()
            }

            if ($null -ne $specification)
            {
                $isEnabled = $specification.Enabled
                $serverName = $specification.Parent.Name
            }
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($null -eq $specification)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.Enable_SqlDscAuditSpecification_Missing -f $Name)
                ErrorId       = 'ESDAS0004'
                ErrorCategory = 'ObjectNotFound'
                TargetObject  = $Name
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        if ($isEnabled)
        {
            return
        }

        $descriptionMessage = $script:localizedData.Enable_SqlDscAuditSpecification_ShouldProcessDescription -f $specification.Name, $serverName
        $confirmationMessage = $script:localizedData.Enable_SqlDscAuditSpecification_ShouldProcessConfirmation -f $specification.Name
        $captionMessage = $script:localizedData.Enable_SqlDscAuditSpecification_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $specification.Enable()
            }
            catch
            {
                $PSCmdlet.WriteError($_)
            }
        }
    }
}
