<#
    .SYNOPSIS
        Updates a server audit.

    .DESCRIPTION
        This command updates an existing server audit on a SQL Server Database Engine
        instance.

    .PARAMETER ServerObject
        Specifies current server connection object.

    .PARAMETER AuditObject
        Specifies an audit object to update.

    .PARAMETER Name
        Specifies the name of the server audit to be updated.

    .PARAMETER AuditFilter
        Specifies the filter that should be used on the audit. See [predicate expression](https://docs.microsoft.com/en-us/sql/t-sql/statements/create-server-audit-transact-sql)
        how to write the syntax for the filter.

    .PARAMETER OnFailure
        Specifies what should happen when writing events to the store fails.
        This can be 'Continue', 'FailOperation', or 'Shutdown'.

    .PARAMETER QueueDelay
        Specifies the maximum delay before a event is written to the store.
        When set to low this could impact server performance.
        When set to high events could be missing when a server crashes.

    .PARAMETER AuditGuid
        Specifies the GUID found in the mirrored database. To support scenarios such
        as database mirroring an audit needs a specific GUID.

    .PARAMETER AllowAuditGuidChange
        Specifies that the audit GUID can be changed by dropping and recreating the
        audit. This parameter is required when modifying the AuditGuid property because
        SQL Server does not allow direct modification of the audit GUID. When specified,
        the audit will be dropped and recreated with all existing properties plus the
        new GUID value. This is a destructive operation that requires explicit opt-in.

    .PARAMETER Force
        Specifies that the audit should be updated without any confirmation.

    .PARAMETER Refresh
        Specifies that the audit object should be refreshed before updating. This
        is helpful when audits could have been modified outside of the **ServerObject**,
        for example through T-SQL. But on instances with a large amount of audits
        it might be better to make sure the ServerObject is recent enough.

    .PARAMETER Path
        Specifies the location where the log files will be placed.

    .PARAMETER ReserveDiskSpace
        Specifies if the needed file space should be reserved. To use this parameter
        the parameter **MaximumFiles** must also be used.

    .PARAMETER MaximumFiles
        Specifies the number of files on disk.

    .PARAMETER MaximumFileSize
        Specifies the maximum file size in units by parameter MaximumFileSizeUnit.
        Minimum allowed value is 2 (MB). It also allowed to set the value to 0 which
        mean unlimited file size.

    .PARAMETER MaximumFileSizeUnit
        Specifies the unit used for the file size. This can be Megabyte, Gigabyte,
        or Terabyte.

    .PARAMETER MaximumRolloverFiles
        Specifies the amount of files on disk before SQL Server starts reusing
        the files. If not specified then it is set to unlimited.

    .PARAMETER PassThru
        If specified the changed audit object will be returned.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Accepts a SQL Server server object via the pipeline.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Audit`

        Accepts a SQL Server audit object via the pipeline.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Audit`

        Returns the updated audit object when using the **PassThru** parameter.

    .OUTPUTS
        None.

        No output when the **PassThru** parameter is not specified.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Set-SqlDscAudit -Name 'MyFileAudit' -Path 'E:\auditFolder' -QueueDelay 1000

        Updates the file audit named **MyFileAudit** by setting the path to 'E:\auditFolder'
        and the queue delay to 1000.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | New-SqlDscAudit -Name 'MyAppLogAudit' -QueueDelay 1000

        Updates the application log audit named **MyAppLogAudit** by setting the
        queue delay to 1000.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Set-SqlDscAudit -Name 'MyFileAudit' -Path 'E:\auditFolder' -QueueDelay 1000 -PassThru

        Updates the file audit named **MyFileAudit** by setting the path to ''E:\auditFolder'
        and the queue delay to 1000, and returns the Audit object.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Set-SqlDscAudit -Name 'MyFileAudit' -AuditGuid '12345678-1234-1234-1234-123456789012' -AllowAuditGuidChange

        Changes the audit GUID by dropping and recreating the audit with the specified GUID.

    .NOTES
        This command has the confirm impact level set to high since an audit is
        unknown to be enable at the point when the command is issued.

        See the SQL Server documentation for more information for the possible
        parameter values to pass to this command: https://docs.microsoft.com/en-us/sql/t-sql/statements/create-server-audit-transact-sql
#>
function Set-SqlDscAudit
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [OutputType([Microsoft.SqlServer.Management.Smo.Audit])]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param
    (
        [Parameter(ParameterSetName = 'ServerObject', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSize', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithMaxFiles', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithMaxRolloverFiles', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxFiles', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxRolloverFiles', Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(ParameterSetName = 'AuditObject', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSize', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithMaxFiles', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithMaxRolloverFiles', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxFiles', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxRolloverFiles', Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Audit]
        $AuditObject,

        [Parameter(ParameterSetName = 'ServerObject', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSize', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithMaxFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithMaxRolloverFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxRolloverFiles', Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter()]
        [System.String]
        $AuditFilter,

        [Parameter()]
        [ValidateSet('Continue', 'FailOperation', 'Shutdown')]
        [System.String]
        $OnFailure,

        [Parameter()]
        [ValidateScript({
                if ($_ -in 1..999 -or $_ -gt 2147483647)
                {
                    throw ($script:localizedData.Audit_QueueDelayParameterValueInvalid -f $_)
                }

                return $true
            })]
        [System.UInt32]
        $QueueDelay,

        [Parameter()]
        [ValidatePattern('^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$')]
        [System.String]
        $AuditGuid,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $AllowAuditGuidChange,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Refresh,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $PassThru,

        [Parameter(ParameterSetName = 'ServerObject')]
        [Parameter(ParameterSetName = 'ServerObjectWithSize')]
        [Parameter(ParameterSetName = 'ServerObjectWithMaxFiles')]
        [Parameter(ParameterSetName = 'ServerObjectWithMaxRolloverFiles')]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxFiles')]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxRolloverFiles')]
        [Parameter(ParameterSetName = 'AuditObject')]
        [Parameter(ParameterSetName = 'AuditObjectWithSize')]
        [Parameter(ParameterSetName = 'AuditObjectWithMaxFiles')]
        [Parameter(ParameterSetName = 'AuditObjectWithMaxRolloverFiles')]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxFiles')]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxRolloverFiles')]
        [ValidateScript({
                if (-not (Test-Path -Path $_ -ErrorAction 'Stop'))
                {
                    throw ($script:localizedData.Audit_PathParameterValueInvalid -f $_)
                }

                return $true
            })]
        [System.String]
        $Path,

        [Parameter(ParameterSetName = 'ServerObjectWithSize', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxRolloverFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSize', Mandatory = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxRolloverFiles', Mandatory = $true)]
        [ValidateScript({
                if ($_ -eq 1 -or $_ -gt 2147483647)
                {
                    throw ($script:localizedData.Audit_MaximumFileSizeParameterValueInvalid -f $_)
                }

                return $true
            })]
        [System.UInt32]
        $MaximumFileSize,

        [Parameter(ParameterSetName = 'ServerObjectWithSize', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxRolloverFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSize', Mandatory = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxRolloverFiles', Mandatory = $true)]
        [ValidateSet('Megabyte', 'Gigabyte', 'Terabyte')]
        [System.String]
        $MaximumFileSizeUnit,

        [Parameter(ParameterSetName = 'ServerObjectWithMaxFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithMaxFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxFiles', Mandatory = $true)]
        [System.UInt32]
        $MaximumFiles,

        [Parameter(ParameterSetName = 'ServerObjectWithMaxFiles')]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxFiles')]
        [Parameter(ParameterSetName = 'AuditObjectWithMaxFiles')]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxFiles')]
        [System.Management.Automation.SwitchParameter]
        $ReserveDiskSpace,

        [Parameter(ParameterSetName = 'ServerObjectWithMaxRolloverFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectWithSizeAndMaxRolloverFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithMaxRolloverFiles', Mandatory = $true)]
        [Parameter(ParameterSetName = 'AuditObjectWithSizeAndMaxRolloverFiles', Mandatory = $true)]
        [ValidateRange(0, 2147483647)]
        [System.UInt32]
        $MaximumRolloverFiles
    )

    process
    {
        if ($Force.IsPresent -and -not $Confirm)
        {
            $ConfirmPreference = 'None'
        }

        if ($PSCmdlet.ParameterSetName -match '^ServerObject')
        {
            $getSqlDscAuditParameters = @{
                ServerObject = $ServerObject
                Name         = $Name
                Refresh      = $Refresh
                ErrorAction  = 'Stop'
            }

            # If this command does not find the audit it will throw an exception.
            try
            {
                $auditObjectArray = Get-SqlDscAudit @getSqlDscAuditParameters
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            # Pick the only object in the array.
            $AuditObject = $auditObjectArray | Select-Object -First 1
        }

        if ($Refresh.IsPresent)
        {
            try
            {
                $AuditObject.Refresh()
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }
        }

        $descriptionMessage = $script:localizedData.Audit_Update_ShouldProcessVerboseDescription -f $AuditObject.Name, $AuditObject.Parent.InstanceName
        $confirmationMessage = $script:localizedData.Audit_Update_ShouldProcessVerboseWarning -f $AuditObject.Name
        $captionMessage = $script:localizedData.Audit_Update_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            # Check if GUID change is requested early, before any other modifications
            if ($PSBoundParameters.ContainsKey('AuditGuid') -and $AuditObject.Guid -ne $AuditGuid)
            {
                # Validate that AllowAuditGuidChange is present
                if (-not $AllowAuditGuidChange.IsPresent)
                {
                    $errorMessage = $script:localizedData.Audit_AuditGuidChangeRequiresAllowParameter -f $AuditObject.Name

                    $errorParameters = @{
                        Exception     = New-Exception -Message $errorMessage
                        ErrorId       = 'SSDA0001'
                        ErrorCategory = 'InvalidOperation'
                        TargetObject  = $AuditObject.Name
                    }

                    $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
                }

                Write-Debug -Message ($script:localizedData.Audit_RecreatingAuditForGuidChange -f $AuditObject.Name, $AuditObject.Parent.InstanceName, $AuditGuid)

                try
                {
                    # Convert audit properties to parameters for New-SqlDscAudit
                    $newAuditParameters = ConvertTo-AuditNewParameterSet -AuditObject $AuditObject -AuditGuid $AuditGuid -ErrorAction 'Stop'

                    # Drop the existing audit using Remove-SqlDscAudit
                    # Use -Confirm:$false since we're already in a confirmed ShouldProcess context
                    $AuditObject | Remove-SqlDscAudit -Confirm:$false -ErrorAction 'Stop'

                    # Create new audit with the same properties using New-SqlDscAudit
                    # Use -Confirm:$false and -PassThru since we're already in a confirmed context and need the object
                    $AuditObject = New-SqlDscAudit @newAuditParameters -Confirm:$false -PassThru -ErrorAction 'Stop'

                    # Remove parameters that should not be passed to recursive call
                    $null = $PSBoundParameters.Remove('AuditGuid')
                    $null = $PSBoundParameters.Remove('AllowAuditGuidChange')
                    $null = $PSBoundParameters.Remove('ServerObject')
                    $null = $PSBoundParameters.Remove('Name')
                    $null = $PSBoundParameters.Remove('Force')
                    $null = $PSBoundParameters.Remove('Refresh')
                    $null = $PSBoundParameters.Remove('PassThru')

                    # Remove common parameters and get the resulting hashtable
                    $remainingParameters = Remove-CommonParameter -Hashtable $PSBoundParameters -ErrorAction 'Stop'

                    # If there are other property-changing parameters to apply, recursively call Set-SqlDscAudit
                    if ($remainingParameters.Count -gt 0)
                    {
                        # Add the new AuditObject parameter
                        $remainingParameters['AuditObject'] = $AuditObject

                        # Recursively call to apply remaining changes
                        $AuditObject = Set-SqlDscAudit @remainingParameters -Confirm:$false -PassThru -ErrorAction 'Stop'
                    }
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }
            }
            else
            {
                # No GUID change (or GUID is the same), proceed with normal property updates

                # Apply other parameter changes
                if ($PSBoundParameters.ContainsKey('Path'))
                {
                    $AuditObject.FilePath = $Path
                }

                if ($PSCmdlet.ParameterSetName -match 'WithSize')
                {
                    $queryMaximumFileSizeUnit = (
                        @{
                            Megabyte = 'MB'
                            Gigabyte = 'GB'
                            Terabyte = 'TB'
                        }
                    ).$MaximumFileSizeUnit

                    $AuditObject.MaximumFileSize = $MaximumFileSize
                    $AuditObject.MaximumFileSizeUnit = $queryMaximumFileSizeUnit
                }

                if ($PSCmdlet.ParameterSetName -match 'MaxFiles')
                {
                    if ($AuditObject.MaximumRolloverFiles)
                    {
                        # Switching to MaximumFiles instead of MaximumRolloverFiles.
                        $AuditObject.MaximumRolloverFiles = 0

                        # Must run method Alter() before setting MaximumFiles.
                        try
                        {
                            $AuditObject.Alter()
                        }
                        catch
                        {
                            $PSCmdlet.ThrowTerminatingError($_)
                        }
                    }

                    $AuditObject.MaximumFiles = $MaximumFiles

                    if ($PSBoundParameters.ContainsKey('ReserveDiskSpace'))
                    {
                        $AuditObject.ReserveDiskSpace = $ReserveDiskSpace.IsPresent
                    }
                }

                if ($PSCmdlet.ParameterSetName -match 'MaxRolloverFiles')
                {
                    if ($AuditObject.MaximumFiles)
                    {
                        # Switching to MaximumRolloverFiles instead of MaximumFiles.
                        $AuditObject.MaximumFiles = 0

                        # Must run method Alter() before setting MaximumRolloverFiles.
                        try
                        {
                            $AuditObject.Alter()
                        }
                        catch
                        {
                            $PSCmdlet.ThrowTerminatingError($_)
                        }
                    }

                    $AuditObject.MaximumRolloverFiles = $MaximumRolloverFiles
                }

                if ($PSBoundParameters.ContainsKey('OnFailure'))
                {
                    $AuditObject.OnFailure = $OnFailure
                }

                if ($PSBoundParameters.ContainsKey('QueueDelay'))
                {
                    $AuditObject.QueueDelay = $QueueDelay
                }

                if ($PSBoundParameters.ContainsKey('AuditFilter'))
                {
                    $AuditObject.Filter = $AuditFilter
                }

                try
                {
                    $AuditObject.Alter()
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }
            }

            if ($PassThru.IsPresent)
            {
                return $AuditObject
            }
        }
    }
}
