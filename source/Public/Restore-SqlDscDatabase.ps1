<#
    .SYNOPSIS
        Restores a SQL Server database from a backup file.

    .DESCRIPTION
        This command restores a SQL Server database from a backup file using SQL
        Server Management Objects (SMO). It supports full, differential, transaction
        log, and file restores with options for file relocation, point-in-time
        recovery, and various recovery states.

    .PARAMETER ServerObject
        Specifies the current server connection object.

    .PARAMETER DatabaseObject
        Specifies a database object to restore to. This is used when restoring
        differential or log backups to an existing database.

    .PARAMETER Name
        Specifies the name of the database to restore to.

    .PARAMETER BackupFile
        Specifies the full path to the backup file. For full and differential
        restores, use the `.bak` extension. For transaction log restores, use
        the `.trn` extension.

    .PARAMETER RestoreType
        Specifies the type of restore to perform. Valid values are 'Full',
        'Differential', 'Log', and 'Files'. Default value is 'Full'.

    .PARAMETER NoRecovery
        Specifies that the database should be left in a restoring state after
        the restore operation. This allows additional differential or log
        backups to be restored. Cannot be used together with Standby.

    .PARAMETER Standby
        Specifies the path to the standby (undo) file. When specified, the
        database is left in standby mode, which allows read-only access while
        additional log backups can still be applied. Cannot be used together
        with NoRecovery.

    .PARAMETER ReplaceDatabase
        Specifies that the existing database should be replaced. This is
        equivalent to the WITH REPLACE option in T-SQL.

    .PARAMETER RelocateFile
        Specifies an array of RelocateFile objects that define how to relocate
        database files during restore. Each RelocateFile object contains a
        LogicalFileName and PhysicalFileName property.

    .PARAMETER Checksum
        Specifies that checksums should be verified during the restore operation.

    .PARAMETER RestrictedUser
        Specifies that access to the restored database should be restricted to
        members of the db_owner, dbcreator, or sysadmin roles.

    .PARAMETER KeepReplication
        Specifies that replication settings should be preserved during restore.

    .PARAMETER FileNumber
        Specifies the backup set number to restore when the backup file contains
        multiple backup sets.

    .PARAMETER ToPointInTime
        Specifies a point in time to restore the database to. This parameter
        is only valid for transaction log restores when the database uses
        the Full or Bulk-Logged recovery model.

    .PARAMETER StopAtMarkName
        Specifies the name of a marked transaction to stop at during restore.
        The restore includes the marked transaction.

    .PARAMETER StopAtMarkAfterDate
        Specifies the date/time after which to look for the mark specified by
        StopAtMarkName. If not specified, the restore stops at the first mark
        with the specified name.

    .PARAMETER StopBeforeMarkName
        Specifies the name of a marked transaction to stop before during restore.
        The restore does not include the marked transaction.

    .PARAMETER StopBeforeMarkAfterDate
        Specifies the date/time after which to look for the mark specified by
        StopBeforeMarkName. If not specified, the restore stops before the first
        mark with the specified name.

    .PARAMETER BlockSize
        Specifies the physical block size in bytes. Supported sizes are 512,
        1024, 2048, 4096, 8192, 16384, 32768, and 65536 bytes.

    .PARAMETER BufferCount
        Specifies the number of I/O buffers to use for the restore operation.

    .PARAMETER MaxTransferSize
        Specifies the maximum transfer size in bytes between SQL Server and
        the backup media.

    .PARAMETER Refresh
        Specifies that the **ServerObject**'s databases should be refreshed before
        accessing the database. This is helpful when databases could have been
        modified outside of the **ServerObject**, for example through T-SQL.

    .PARAMETER Force
        Specifies that the restore should be performed without any confirmation.

    .PARAMETER PassThru
        Specifies that the restored database object should be returned.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Restore-SqlDscDatabase -Name 'MyDatabase' -BackupFile 'C:\Backups\MyDatabase.bak'

        Performs a full restore of the database named **MyDatabase** from the
        specified backup file.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Restore-SqlDscDatabase -Name 'MyDatabase' -BackupFile 'C:\Backups\MyDatabase.bak' -ReplaceDatabase -Force

        Performs a full restore of the database named **MyDatabase**, replacing
        the existing database without prompting for confirmation.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Restore-SqlDscDatabase -Name 'MyDatabase' -BackupFile 'C:\Backups\MyDatabase.bak' -NoRecovery
        $serverObject | Restore-SqlDscDatabase -Name 'MyDatabase' -BackupFile 'C:\Backups\MyDatabase_Diff.bak' -RestoreType 'Differential' -NoRecovery
        $serverObject | Restore-SqlDscDatabase -Name 'MyDatabase' -BackupFile 'C:\Backups\MyDatabase.trn' -RestoreType 'Log'

        Performs a restore sequence: full backup with NORECOVERY, differential
        backup with NORECOVERY, and finally a transaction log backup with RECOVERY.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $relocateFiles = @(
            [Microsoft.SqlServer.Management.Smo.RelocateFile]::new('MyDatabase', 'D:\SQLData\MyDatabase.mdf')
            [Microsoft.SqlServer.Management.Smo.RelocateFile]::new('MyDatabase_log', 'L:\SQLLogs\MyDatabase_log.ldf')
        )
        $serverObject | Restore-SqlDscDatabase -Name 'MyDatabase' -BackupFile 'C:\Backups\MyDatabase.bak' -RelocateFile $relocateFiles

        Performs a full restore with specific file relocations using RelocateFile
        objects.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Restore-SqlDscDatabase -Name 'MyDatabase' -BackupFile 'C:\Backups\MyDatabase.trn' -RestoreType 'Log' -ToPointInTime '2024-01-15T14:30:00'

        Performs a point-in-time restore of a transaction log backup.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Server object accepted from the pipeline (ServerObject parameter sets).

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Database`

        Database object accepted from the pipeline (DatabaseObject parameter sets).

    .OUTPUTS
        None. By default, this command returns no output.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Database`

        When PassThru is specified, returns the restored database object.
#>
function Restore-SqlDscDatabase
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [OutputType([Microsoft.SqlServer.Management.Smo.Database])]
    [CmdletBinding(DefaultParameterSetName = 'ServerObject', SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param
    (
        [Parameter(ParameterSetName = 'ServerObject', Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(ParameterSetName = 'DatabaseObject', Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Database]
        $DatabaseObject,

        [Parameter(ParameterSetName = 'ServerObject', Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Name,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $BackupFile,

        [Parameter()]
        [ValidateSet('Full', 'Differential', 'Log', 'Files')]
        [System.String]
        $RestoreType = 'Full',

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $NoRecovery,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Standby,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $ReplaceDatabase,

        [Parameter(ParameterSetName = 'ServerObject')]
        [Parameter(ParameterSetName = 'DatabaseObject')]
        [Microsoft.SqlServer.Management.Smo.RelocateFile[]]
        $RelocateFile,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Checksum,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $RestrictedUser,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $KeepReplication,

        [Parameter()]
        [ValidateRange(1, 2147483647)]
        [System.Int32]
        $FileNumber,

        [Parameter()]
        [System.DateTime]
        $ToPointInTime,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $StopAtMarkName,

        [Parameter()]
        [System.DateTime]
        $StopAtMarkAfterDate,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $StopBeforeMarkName,

        [Parameter()]
        [System.DateTime]
        $StopBeforeMarkAfterDate,

        [Parameter()]
        [ValidateSet(512, 1024, 2048, 4096, 8192, 16384, 32768, 65536)]
        [System.Int32]
        $BlockSize,

        [Parameter()]
        [ValidateRange(1, 2147483647)]
        [System.Int32]
        $BufferCount,

        [Parameter()]
        [ValidateRange(1, 4194304)]
        [System.Int32]
        $MaxTransferSize,

        [Parameter(ParameterSetName = 'ServerObject')]
        [System.Management.Automation.SwitchParameter]
        $Refresh,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $PassThru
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
        # Validate that NoRecovery and Standby are not both specified
        if ($NoRecovery.IsPresent -and $PSBoundParameters.ContainsKey('Standby'))
        {
            $errorMessage = $script:localizedData.Restore_SqlDscDatabase_StandbyConflict

            $errorParameters = @{
                Exception     = New-ArgumentException -Message $errorMessage -ArgumentName 'Standby' -PassThru
                ErrorId       = 'RSDD0006'
                ErrorCategory = 'InvalidArgument'
                TargetObject  = $Standby
            }

            $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
        }

        if ($PSCmdlet.ParameterSetName -eq 'ServerObject')
        {
            if ($Refresh.IsPresent)
            {
                # Refresh the server object's databases collection
                try
                {
                    $ServerObject.Databases.Refresh()
                }
                catch
                {
                    $PSCmdlet.WriteError($_)
                    return
                }
            }
        }
        else
        {
            $Name = $DatabaseObject.Name
            $ServerObject = $DatabaseObject.Parent
        }

        <#
            Check if database exists when not using ReplaceDatabase.
            For full restores, require explicit ReplaceDatabase to avoid accidental overwrite.
            Differential, log, and file restores require an existing database in a restoring state.
        #>
        try
        {
            $existingDatabase = $ServerObject.Databases[$Name]
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($existingDatabase -and $RestoreType -eq 'Full' -and -not $ReplaceDatabase.IsPresent)
        {
            $errorMessage = $script:localizedData.Restore_SqlDscDatabase_DatabaseExists -f $Name

            $errorParameters = @{
                Exception     = New-InvalidOperationException -Message $errorMessage -PassThru
                ErrorId       = 'RSDD0001'
                ErrorCategory = 'ResourceExists'
                TargetObject  = $Name
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        # Get the localized restore type description for messages
        $restoreTypeDescription = switch ($RestoreType)
        {
            'Full'
            {
                $script:localizedData.Restore_SqlDscDatabase_RestoreType_Full
            }
            'Differential'
            {
                $script:localizedData.Restore_SqlDscDatabase_RestoreType_Differential
            }
            'Log'
            {
                $script:localizedData.Restore_SqlDscDatabase_RestoreType_Log
            }
            'Files'
            {
                $script:localizedData.Restore_SqlDscDatabase_RestoreType_Files
            }
        }

        try
        {
            if ($RestoreType -ne 'Log')
            {
                # Point-in-time and mark parameters require a log restore.
                $assertParameters = @{
                    BoundParameterList = $PSBoundParameters
                    NotAllowedList     = @(
                        'ToPointInTime'
                        'StopAtMarkName'
                        'StopAtMarkAfterDate'
                        'StopBeforeMarkName'
                        'StopBeforeMarkAfterDate'
                    )
                    ErrorAction        = 'Stop'
                }

                Assert-BoundParameter @assertParameters
            }
            else
            {
                # Each AfterDate parameter requires its corresponding mark name.
                foreach ($mark in @('StopAtMark', 'StopBeforeMark'))
                {
                    $assertParameters = @{
                        BoundParameterList = $PSBoundParameters
                        RequiredParameter  = '{0}Name' -f $mark
                        IfParameterPresent = @('{0}AfterDate' -f $mark)
                        ErrorAction        = 'Stop'
                    }

                    Assert-BoundParameter @assertParameters
                }
            }
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        $descriptionMessage = $script:localizedData.Restore_SqlDscDatabase_ShouldProcessVerboseDescription -f $restoreTypeDescription, $Name, $BackupFile, $ServerObject.InstanceName
        $confirmationMessage = $script:localizedData.Restore_SqlDscDatabase_ShouldProcessVerboseWarning -f $restoreTypeDescription, $Name
        $captionMessage = $script:localizedData.Restore_SqlDscDatabase_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            Write-Debug -Message ($script:localizedData.Restore_SqlDscDatabase_Restoring -f $restoreTypeDescription, $Name, $BackupFile)

            try
            {
                # Create the restore object
                $restore = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Restore' -ErrorAction 'Stop'

                # Set the database name
                $restore.Database = $Name

                # Set the restore action type based on RestoreType parameter
                switch ($RestoreType)
                {
                    'Full'
                    {
                        $restore.Action = [Microsoft.SqlServer.Management.Smo.RestoreActionType]::Database
                    }

                    'Differential'
                    {
                        $restore.Action = [Microsoft.SqlServer.Management.Smo.RestoreActionType]::Database
                    }

                    'Log'
                    {
                        $restore.Action = [Microsoft.SqlServer.Management.Smo.RestoreActionType]::Log
                    }

                    'Files'
                    {
                        $restore.Action = [Microsoft.SqlServer.Management.Smo.RestoreActionType]::Files
                    }
                }

                # Create and add the backup device
                $backupDevice = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.BackupDeviceItem' -ArgumentList $BackupFile, 'File' -ErrorAction 'Stop'
                $restore.Devices.Add($backupDevice)

                # Set recovery options
                if ($NoRecovery.IsPresent)
                {
                    $restore.NoRecovery = $true
                }
                elseif ($PSBoundParameters.ContainsKey('Standby'))
                {
                    # When using Standby mode, NoRecovery must be set to true
                    $restore.NoRecovery = $true
                    $restore.StandbyFile = $Standby
                }
                else
                {
                    # Explicitly set NoRecovery to false to ensure the database is brought online
                    $restore.NoRecovery = $false
                }

                if ($ReplaceDatabase.IsPresent)
                {
                    $restore.ReplaceDatabase = $true
                }

                # Handle file relocation
                if ($PSBoundParameters.ContainsKey('RelocateFile'))
                {
                    foreach ($file in $RelocateFile)
                    {
                        $restore.RelocateFiles.Add($file)
                    }
                }

                # Set optional properties
                if ($Checksum.IsPresent)
                {
                    $restore.Checksum = $true
                }

                if ($RestrictedUser.IsPresent)
                {
                    $restore.RestrictedUser = $true
                }

                if ($KeepReplication.IsPresent)
                {
                    $restore.KeepReplication = $true
                }

                if ($PSBoundParameters.ContainsKey('FileNumber'))
                {
                    $restore.FileNumber = $FileNumber
                }

                if ($PSBoundParameters.ContainsKey('ToPointInTime'))
                {
                    $restore.ToPointInTime = $ToPointInTime.ToString('yyyy-MM-ddTHH:mm:ss', [System.Globalization.CultureInfo]::InvariantCulture)
                }

                if ($PSBoundParameters.ContainsKey('StopAtMarkName'))
                {
                    $restore.StopAtMarkName = $StopAtMarkName

                    if ($PSBoundParameters.ContainsKey('StopAtMarkAfterDate'))
                    {
                        $restore.StopAtMarkAfterDate = $StopAtMarkAfterDate.ToString('yyyy-MM-ddTHH:mm:ss', [System.Globalization.CultureInfo]::InvariantCulture)
                    }
                }

                if ($PSBoundParameters.ContainsKey('StopBeforeMarkName'))
                {
                    $restore.StopBeforeMarkName = $StopBeforeMarkName

                    if ($PSBoundParameters.ContainsKey('StopBeforeMarkAfterDate'))
                    {
                        $restore.StopBeforeMarkAfterDate = $StopBeforeMarkAfterDate.ToString('yyyy-MM-ddTHH:mm:ss', [System.Globalization.CultureInfo]::InvariantCulture)
                    }
                }

                # Performance options
                if ($PSBoundParameters.ContainsKey('BlockSize'))
                {
                    $restore.BlockSize = $BlockSize
                }

                if ($PSBoundParameters.ContainsKey('BufferCount'))
                {
                    $restore.BufferCount = $BufferCount
                }

                if ($PSBoundParameters.ContainsKey('MaxTransferSize'))
                {
                    $restore.MaxTransferSize = $MaxTransferSize
                }

                # Perform the restore
                $restore.SqlRestore($ServerObject)

                Write-Debug -Message ($script:localizedData.Restore_SqlDscDatabase_Success -f $restoreTypeDescription, $Name)

                if ($PassThru.IsPresent)
                {
                    # Refresh the databases collection to get the restored database
                    $ServerObject.Databases.Refresh()
                    $ServerObject.Databases[$Name]
                }
            }
            catch
            {
                $errorMessage = $script:localizedData.Restore_SqlDscDatabase_Failed -f $restoreTypeDescription, $Name, $ServerObject.InstanceName

                $errorParameters = @{
                    Exception     = New-InvalidOperationException -Message $errorMessage -ErrorRecord $_ -PassThru
                    ErrorId       = 'RSDD0003'
                    ErrorCategory = 'InvalidOperation'
                    TargetObject  = $Name
                }

                $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            }
        }
    }
}
