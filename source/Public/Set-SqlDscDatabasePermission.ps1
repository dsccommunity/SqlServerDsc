<#
    .SYNOPSIS
        Set permission for a database principal.

    .DESCRIPTION
        Set permission for a database principal.

    .PARAMETER ServerObject
        Specifies current server connection object.

    .PARAMETER DatabaseName
        Specifies the database name.

    .PARAMETER Name
        Specifies the name of the database principal for which the permissions are
        set.

    .PARAMETER State
        Specifies the state of the permission.

    .PARAMETER Permission
        Specifies the permissions.

    .PARAMETER WithGrant
        Specifies that the principal should also be granted the right to grant
        other principals the same permission. This parameter is only valid when
        parameter **State** is set to `Grant` or `Revoke`. When the parameter
        **State** is set to `Revoke` the right to grant will also be revoked,
        and the revocation will cascade.

    .PARAMETER Force
        Specifies that the permissions should be set without any confirmation.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        The SQL Server instance connection object to configure.

    .OUTPUTS
        None.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        $setPermission = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
            Connect = $true
            Update = $true
        }
        Set-SqlDscDatabasePermission -ServerObject $serverInstance -DatabaseName 'MyDatabase' -Name 'MyPrincipal' -State 'Grant' -Permission $setPermission

        Sets the permissions for the principal 'MyPrincipal'.

    .NOTES
        The database and principal must exist. Fixed database roles such as
        _db_datareader_ are excluded. The command stops if the database or
        principal is missing or the permission change fails.
#>
function Set-SqlDscDatabasePermission
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DatabaseName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter(Mandatory = $true)]
        [ValidateSet('Grant', 'Deny', 'Revoke')]
        [System.String]
        $State,

        [Parameter(Mandatory = $true)]
        [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet]
        $Permission,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $WithGrant,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    process
    {
        if ($State -eq 'Deny' -and $WithGrant.IsPresent)
        {
            Write-Warning -Message $script:localizedData.DatabasePermission_IgnoreWithGrantForStateDeny
        }

        if ($Force.IsPresent -and -not $Confirm)
        {
            $ConfirmPreference = 'None'
        }

        $sqlDatabaseObject = $null

        try
        {
            $databaseCollection = $ServerObject.PSObject.Properties['Databases'].get_Value()

            if ($null -ne $databaseCollection)
            {
                $sqlDatabaseObject = $databaseCollection.get_Item($DatabaseName)
            }
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($sqlDatabaseObject)
        {
            $testSqlDscIsDatabasePrincipalParameters = @{
                ServerObject      = $ServerObject
                DatabaseName      = $DatabaseName
                Name              = $Name
                ExcludeFixedRoles = $true
            }

            try
            {
                $isDatabasePrincipal = Test-SqlDscIsDatabasePrincipal @testSqlDscIsDatabasePrincipalParameters -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            if ($isDatabasePrincipal)
            {
                # Get the permissions names that are set to $true in the DatabasePermissionSet.
                try
                {
                    $permissionName = $Permission |
                        Get-Member -MemberType 'Property' -ErrorAction 'Stop' |
                        Select-Object -ExpandProperty 'Name' |
                        Where-Object -FilterScript {
                            $Permission.$_
                        }
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }

                $descriptionMessage = $script:localizedData.DatabasePermission_ChangePermissionShouldProcessVerboseDescription -f $Name, $DatabaseName, $ServerObject.InstanceName
                $confirmationMessage = $script:localizedData.DatabasePermission_ChangePermissionShouldProcessVerboseWarning -f $Name
                $captionMessage = $script:localizedData.DatabasePermission_ChangePermissionShouldProcessCaption

                if (-not $PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
                {
                    # Return without doing anything if the user did not want to continue processing.
                    return
                }

                try
                {
                    switch ($State)
                    {
                        'Grant'
                        {
                            Write-Verbose -Message (
                                $script:localizedData.DatabasePermission_GrantPermission -f ($permissionName -join ','), $Name
                            )

                            if ($WithGrant.IsPresent)
                            {
                                $sqlDatabaseObject.Grant($Permission, $Name, $true)
                            }
                            else
                            {
                                $sqlDatabaseObject.Grant($Permission, $Name)
                            }
                        }

                        'Deny'
                        {
                            Write-Verbose -Message (
                                $script:localizedData.DatabasePermission_DenyPermission -f ($permissionName -join ','), $Name
                            )

                            $sqlDatabaseObject.Deny($Permission, $Name)
                        }

                        'Revoke'
                        {
                            Write-Verbose -Message (
                                $script:localizedData.DatabasePermission_RevokePermission -f ($permissionName -join ','), $Name
                            )

                            if ($WithGrant.IsPresent)
                            {
                                $sqlDatabaseObject.Revoke($Permission, $Name, $false, $true)
                            }
                            else
                            {
                                $sqlDatabaseObject.Revoke($Permission, $Name)
                            }
                        }
                    }
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }
            }
            else
            {
                $missingPrincipalMessage = $script:localizedData.DatabasePermission_MissingPrincipal -f $Name, $DatabaseName

                $errorParameters = @{
                    Exception     = New-Exception -Message $missingPrincipalMessage
                    ErrorId       = 'GSDDP0001'
                    ErrorCategory = 'InvalidOperation'
                    TargetObject  = $Name
                }

                $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
            }
        }
        else
        {
            $missingDatabaseMessage = $script:localizedData.DatabasePermission_MissingDatabase -f $DatabaseName

            $errorParameters = @{
                Exception     = New-Exception -Message $missingDatabaseMessage
                ErrorId       = 'GSDDP0002'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = $DatabaseName
            }

            $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
        }
    }
}
