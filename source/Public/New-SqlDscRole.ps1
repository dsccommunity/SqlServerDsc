<#
    .SYNOPSIS
        Creates a new server role in a SQL Server Database Engine instance.

    .DESCRIPTION
        This command creates a new server role in a SQL Server Database Engine instance.

    .PARAMETER ServerObject
        Specifies current server connection object.

    .PARAMETER Name
        Specifies the name of the server role to be created.

    .PARAMETER Owner
        Specifies the owner of the server role. If not specified, the role
        will be owned by the login that creates it.

    .PARAMETER Force
        Specifies that the role should be created without any confirmation.

    .PARAMETER Refresh
        Specifies that the **ServerObject**'s roles should be refreshed before
        creating the role object. This is helpful when roles could have been
        modified outside of the **ServerObject**, for example through T-SQL. But
        on instances with a large amount of roles it might be better to make
        sure the **ServerObject** is recent enough.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | New-SqlDscRole -Name 'MyCustomRole'

        Creates a new server role named **MyCustomRole**.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | New-SqlDscRole -Name 'MyCustomRole' -Owner 'MyOwner' -Force

        Creates a new server role named **MyCustomRole** with the specified owner
        without prompting for confirmation.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Accepts input via the pipeline.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.ServerRole`

        Returns the newly created server role.
#>
function New-SqlDscRole
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [OutputType([Microsoft.SqlServer.Management.Smo.ServerRole])]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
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
        [System.String]
        $Owner,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Refresh
    )

    begin
    {
        if ($Force.IsPresent -and -not $Confirm)
        {
            $ConfirmPreference = 'None'
        }
    }

    process
    {
        if ($Refresh.IsPresent)
        {
            # Refresh the server object's roles collection
            try
            {
                $ServerObject.Roles.Refresh()
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }

        # Check if the role already exists
        if ($ServerObject.Roles[$Name])
        {
            $errorMessage = $script:localizedData.Role_AlreadyExists -f $Name, $ServerObject.InstanceName

            $errorParameters = @{
                Exception     = New-InvalidOperationException -Message $errorMessage -PassThru
                ErrorId       = 'NSDR0001'
                ErrorCategory = 'ResourceExists'
                TargetObject  = $Name
            }

            $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
        }

        $descriptionMessage = $script:localizedData.Role_Create_ShouldProcessDescription -f $Name, $ServerObject.InstanceName
        $confirmationMessage = $script:localizedData.Role_Create_ShouldProcessConfirmation -f $Name
        $captionMessage = $script:localizedData.Role_Create_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $serverRole = New-Object -TypeName Microsoft.SqlServer.Management.Smo.ServerRole -ArgumentList $ServerObject, $Name -ErrorAction 'Stop'

                if ($PSBoundParameters.ContainsKey('Owner'))
                {
                    $serverRole.Owner = $Owner
                }

                $serverRole.Create()

                return $serverRole
            }
            catch
            {
                $errorMessage = $script:localizedData.Role_CreateFailed -f $Name, $ServerObject.InstanceName

                $errorParameters = @{
                    Exception     = New-InvalidOperationException -Message $errorMessage -ErrorRecord $_ -PassThru
                    ErrorId       = 'NSDR0002'
                    ErrorCategory = 'InvalidOperation'
                    TargetObject  = $Name
                }

                $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
            }
        }
    }
}
