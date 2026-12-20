<#
    .SYNOPSIS
        Sets the default filegroup for a database in a SQL Server Database Engine instance.

    .DESCRIPTION
        This command sets the default filegroup or default FILESTREAM filegroup for a
        database in a SQL Server Database Engine instance.

        The filegroup must exist in the database. The command uses the SetDefaultFileGroup()
        or SetDefaultFileStreamFileGroup() methods on the SMO Database object to change
        the default filegroup.

        The command checks that the filegroup exists and has the correct
        type before confirmation, including when you specify **WhatIf**.
        After confirmation, it refreshes the filegroups and repeats these
        checks before it reads IsDefault. After a successful change, it
        refreshes the filegroups again to clear the previous default flag.

        SMO can return a null database-level default when it cannot read
        the database properties through a separate connection.

    .PARAMETER ServerObject
        Specifies current server connection object.

    .PARAMETER Name
        Specifies the name of the database to modify.

    .PARAMETER DatabaseObject
        Specifies the database object to modify (from Get-SqlDscDatabase).

    .PARAMETER Refresh
        Specifies that the **ServerObject**'s databases should be refreshed before
        trying to get the database object. This is helpful when databases could have been
        modified outside of the **ServerObject**, for example through T-SQL. But
        on instances with a large amount of databases it might be better to make
        sure the **ServerObject** is recent enough.

        This parameter is only used when setting the default filegroup using **ServerObject**
        and **Name** parameters.

    .PARAMETER DefaultFileGroup
        Specifies the name of the filegroup that should be set as the default filegroup
        for the database. This is mutually exclusive with **DefaultFileStreamFileGroup**.

    .PARAMETER DefaultFileStreamFileGroup
        Specifies the name of the filegroup that should be set as the default FILESTREAM
        filegroup for the database. This is mutually exclusive with **DefaultFileGroup**.

    .PARAMETER Force
        Specifies that the default filegroup should be modified without any confirmation.

    .PARAMETER PassThru
        Returns the refreshed database object. To check the default, read
        IsDefault on the corresponding member of the FileGroups collection.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        Set-SqlDscDatabaseDefaultFileGroup -ServerObject $serverObject -Name 'MyDatabase' -DefaultFileGroup 'UserData'

        Sets the default filegroup of the database named **MyDatabase** to **UserData**.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        Set-SqlDscDatabaseDefaultFileGroup -ServerObject $serverObject -Name 'MyDatabase' -DefaultFileStreamFileGroup 'FileStreamData'

        Sets the default FILESTREAM filegroup of the database named **MyDatabase** to **FileStreamData**.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $databaseObject = $serverObject | Get-SqlDscDatabase -Name 'MyDatabase'
        Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $databaseObject -DefaultFileGroup 'UserData' -Force

        Sets the default filegroup of the database using a database object without prompting for confirmation.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $databaseObject = $serverObject | Get-SqlDscDatabase -Name 'MyDatabase'
        Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $databaseObject -DefaultFileStreamFileGroup 'FileStreamData'

        Sets the default FILESTREAM filegroup of the database using a database object.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        Set-SqlDscDatabaseDefaultFileGroup -ServerObject $serverObject -Name 'MyDatabase' -DefaultFileGroup 'UserData' -PassThru

        Sets the default filegroup and returns the updated database object.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Database`

        The database object to modify (from Get-SqlDscDatabase).

    .OUTPUTS
        None.

        No output is returned by default.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Database`

        Returns the database object when PassThru is specified.
#>
function Set-SqlDscDatabaseDefaultFileGroup
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues.')]
    [OutputType()]
    [OutputType([Microsoft.SqlServer.Management.Smo.Database])]
    [CmdletBinding(DefaultParameterSetName = 'ServerObjectSet', SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param
    (
        [Parameter(ParameterSetName = 'ServerObjectSet', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectSetFileStream', Mandatory = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(ParameterSetName = 'ServerObjectSet', Mandatory = $true)]
        [Parameter(ParameterSetName = 'ServerObjectSetFileStream', Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Name,

        [Parameter(ParameterSetName = 'ServerObjectSet')]
        [Parameter(ParameterSetName = 'ServerObjectSetFileStream')]
        [System.Management.Automation.SwitchParameter]
        $Refresh,

        [Parameter(ParameterSetName = 'DatabaseObjectSet', Mandatory = $true, ValueFromPipeline = $true)]
        [Parameter(ParameterSetName = 'DatabaseObjectSetFileStream', Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Database]
        $DatabaseObject,

        [Parameter(ParameterSetName = 'ServerObjectSet', Mandatory = $true)]
        [Parameter(ParameterSetName = 'DatabaseObjectSet', Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $DefaultFileGroup,

        [Parameter(ParameterSetName = 'ServerObjectSetFileStream', Mandatory = $true)]
        [Parameter(ParameterSetName = 'DatabaseObjectSetFileStream', Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $DefaultFileStreamFileGroup,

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
        # Get the database object based on the parameter set
        switch -Wildcard ($PSCmdlet.ParameterSetName)
        {
            'ServerObjectSet*'
            {
                $previousErrorActionPreference = $ErrorActionPreference
                $ErrorActionPreference = 'Stop'

                $sqlDatabaseObject = $ServerObject |
                    Get-SqlDscDatabase -Name $Name -Refresh:$Refresh -ErrorAction 'Stop'

                $ErrorActionPreference = $previousErrorActionPreference
            }

            'DatabaseObjectSet*'
            {
                $sqlDatabaseObject = $DatabaseObject
            }
        }

        $isRowFileGroup = $PSBoundParameters.ContainsKey('DefaultFileGroup')

        if ($isRowFileGroup)
        {
            $fileGroupName = $DefaultFileGroup
            $expectedType = 'RowsFileGroup'
            $description = $script:localizedData.DatabaseDefaultFileGroup_Set_ShouldProcessVerboseDescription_DefaultFileGroup
            $confirmation = $script:localizedData.DatabaseDefaultFileGroup_Set_ShouldProcessVerboseWarning_DefaultFileGroup
            $alreadyCorrect = $script:localizedData.DatabaseDefaultFileGroup_AlreadyCorrect_DefaultFileGroup
            $updating = $script:localizedData.DatabaseDefaultFileGroup_Updating_DefaultFileGroup
            $updated = $script:localizedData.DatabaseDefaultFileGroup_Updated_DefaultFileGroup
            $setFailed = $script:localizedData.DatabaseDefaultFileGroup_SetFailed_DefaultFileGroup
            $errorId = 'SSDDFG0004'
        }
        else
        {
            $fileGroupName = $DefaultFileStreamFileGroup
            $expectedType = 'FileStreamDataFileGroup'
            $description = $script:localizedData.DatabaseDefaultFileGroup_Set_ShouldProcessVerboseDescription_DefaultFileStreamFileGroup
            $confirmation = $script:localizedData.DatabaseDefaultFileGroup_Set_ShouldProcessVerboseWarning_DefaultFileStreamFileGroup
            $alreadyCorrect = $script:localizedData.DatabaseDefaultFileGroup_AlreadyCorrect_DefaultFileStreamFileGroup
            $updating = $script:localizedData.DatabaseDefaultFileGroup_Updating_DefaultFileStreamFileGroup
            $updated = $script:localizedData.DatabaseDefaultFileGroup_Updated_DefaultFileStreamFileGroup
            $setFailed = $script:localizedData.DatabaseDefaultFileGroup_SetFailed_DefaultFileStreamFileGroup
            $errorId = 'SSDDFG0008'
        }

        $databaseName = $sqlDatabaseObject.Name
        $fileGroups = $sqlDatabaseObject.FileGroups

        # Report validation errors from the public command so the error ID includes its name.
        $callingCommand = $PSCmdlet
        $getValidatedFileGroup = {
            param
            (
                [Parameter(Mandatory = $true)]
                [System.Boolean]
                $RefreshFileGroups
            )

            try
            {
                if ($RefreshFileGroups)
                {
                    $fileGroups.Refresh($true)
                }

                $fileGroup = $fileGroups[$fileGroupName]
            }
            catch
            {
                $callingCommand.ThrowTerminatingError($_)
            }

            if ($null -eq $fileGroup)
            {
                $errorMessage = $script:localizedData.DatabaseDefaultFileGroup_NotFound -f $fileGroupName, $databaseName
                $exception = New-Exception -Message $errorMessage
                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDDFG0010' -ErrorCategory 'ObjectNotFound' -TargetObject $fileGroupName
                $callingCommand.ThrowTerminatingError($errorRecord)
            }

            # Both SMO setters can change either type of filegroup.
            if ($fileGroup.FileGroupType -ne $expectedType)
            {
                $errorMessage = $script:localizedData.DatabaseDefaultFileGroup_WrongType -f $fileGroupName, $databaseName, $expectedType
                $exception = New-Exception -Message $errorMessage
                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDDFG0009' -ErrorCategory 'InvalidArgument' -TargetObject $fileGroup
                $callingCommand.ThrowTerminatingError($errorRecord)
            }

            return $fileGroup
        }

        # Get-SqlDscDatabase already refreshed the filegroups if Refresh was specified.
        $null = & $getValidatedFileGroup -RefreshFileGroups (-not $Refresh.IsPresent)

        $descriptionMessage = $description -f $databaseName, $fileGroupName, $sqlDatabaseObject.Parent.InstanceName
        $confirmationMessage = $confirmation -f $databaseName, $fileGroupName
        $captionMessage = $script:localizedData.DatabaseDefaultFileGroup_Set_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            # Another connection can change the default or replace the filegroup during confirmation.
            $fileGroup = & $getValidatedFileGroup -RefreshFileGroups $true

            if ($fileGroup.IsDefault)
            {
                Write-Debug -Message ($alreadyCorrect -f $databaseName, $fileGroupName)
            }
            else
            {
                Write-Debug -Message ($updating -f $databaseName, $fileGroupName)

                try
                {
                    if ($isRowFileGroup)
                    {
                        $sqlDatabaseObject.SetDefaultFileGroup($fileGroupName)
                    }
                    else
                    {
                        $sqlDatabaseObject.SetDefaultFileStreamFileGroup($fileGroupName)
                    }
                }
                catch
                {
                    $errorMessage = $setFailed -f $databaseName, $fileGroupName
                    $exception = New-Exception -Message $errorMessage -ErrorRecord $_
                    $errorRecord = New-ErrorRecord -Exception $exception -ErrorId $errorId -ErrorCategory 'InvalidOperation' -TargetObject $sqlDatabaseObject
                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }

                # Refresh both the previous and the new default on the caller's object.
                $fileGroups.Refresh($true)
                Write-Debug -Message ($updated -f $databaseName, $fileGroupName)
            }

            if ($PassThru.IsPresent)
            {
                $sqlDatabaseObject.Refresh()

                $sqlDatabaseObject
            }
        }
    }
}
