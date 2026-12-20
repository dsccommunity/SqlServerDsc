<#
    .SYNOPSIS
        Sets the default full-text catalog for a database in a SQL Server Database Engine instance.

    .DESCRIPTION
        This command sets the default full-text catalog for a database in a SQL Server
        Database Engine instance. The catalog name must be a valid full-text catalog
        that exists in the database. The command uses the SetDefaultFullTextCatalog()
        method on the SMO Database object to set the default catalog.

        Without **Refresh**, the command uses the cached catalog flags to
        decide whether to change the default. If you specify **PassThru**
        without **Refresh**, the returned database object can be stale.
        For example, both the previous and the new default catalog can
        have IsDefault set to true.

        To check the default, use `Get-SqlDscDatabase -Refresh` and read the
        IsDefault property of the catalog in the FullTextCatalogs collection.
        The SMO DefaultFullTextCatalog property can return an empty name
        after a database refresh.

    .PARAMETER ServerObject
        Specifies current server connection object.

    .PARAMETER Name
        Specifies the name of the database to modify.

    .PARAMETER DatabaseObject
        Specifies the database object to modify (from Get-SqlDscDatabase).

    .PARAMETER Refresh
        Refreshes the server's database collection before the command gets the
        named database. Use this parameter with **ServerObject** and **Name**.
        The command refreshes the full-text catalogs again after confirmation
        and after a successful change. If the last refresh fails, the command
        reports `SSDDF0006` and returns no object. The change remains in effect.

    .PARAMETER CatalogName
        Specifies the name of the full-text catalog to set as the default for the database.

    .PARAMETER Force
        Specifies that the default full-text catalog should be modified without any confirmation.

    .PARAMETER PassThru
        Returns the database object even if the specified catalog is already
        the default. Without **Refresh**, the object can contain stale catalog
        flags. If you supply **DatabaseObject**, use `Get-SqlDscDatabase -Refresh`
        to read the current flags after the change.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        Set-SqlDscDatabaseDefaultFullTextCatalog -ServerObject $serverObject -Name 'MyDatabase' -CatalogName 'MyCatalog'

        Sets the default full-text catalog of the database named **MyDatabase** to **MyCatalog**.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $databaseObject = $serverObject | Get-SqlDscDatabase -Name 'MyDatabase'
        Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $databaseObject -CatalogName 'MyCatalog' -Force

        Sets the default full-text catalog using a database object without prompting for confirmation.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $database = Set-SqlDscDatabaseDefaultFullTextCatalog -ServerObject $serverObject -Name 'MyDatabase' -CatalogName 'MyCatalog' -Refresh -PassThru
        $database.FullTextCatalogs['MyCatalog'].IsDefault

        Sets the default full-text catalog and checks the result on the returned database.

    .EXAMPLE
        $databaseObject | Set-SqlDscDatabaseDefaultFullTextCatalog -CatalogName 'MyCatalog'

        Sets the default full-text catalog using pipeline input.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Database`

        The database object to modify (from Get-SqlDscDatabase).

    .OUTPUTS
        None.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Database`

        The database object if you specify **PassThru**.
#>
function Set-SqlDscDatabaseDefaultFullTextCatalog
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues.')]
    [OutputType()]
    [OutputType([Microsoft.SqlServer.Management.Smo.Database])]
    [CmdletBinding(DefaultParameterSetName = 'ServerObjectSet', SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param
    (
        [Parameter(ParameterSetName = 'ServerObjectSet', Mandatory = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(ParameterSetName = 'ServerObjectSet', Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Name,

        [Parameter(ParameterSetName = 'ServerObjectSet')]
        [System.Management.Automation.SwitchParameter]
        $Refresh,

        [Parameter(ParameterSetName = 'DatabaseObjectSet', Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Database]
        $DatabaseObject,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $CatalogName,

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
        switch ($PSCmdlet.ParameterSetName)
        {
            'ServerObjectSet'
            {
                $previousErrorActionPreference = $ErrorActionPreference
                $ErrorActionPreference = 'Stop'

                $sqlDatabaseObject = $ServerObject |
                    Get-SqlDscDatabase -Name $Name -Refresh:($Refresh.IsPresent) -ErrorAction 'Stop'

                $ErrorActionPreference = $previousErrorActionPreference
            }

            'DatabaseObjectSet'
            {
                $sqlDatabaseObject = $DatabaseObject
            }
        }

        $descriptionMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_Set_ShouldProcessVerboseDescription -f $sqlDatabaseObject.Name, $CatalogName, $sqlDatabaseObject.Parent.InstanceName
        $confirmationMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_Set_ShouldProcessVerboseWarning -f $sqlDatabaseObject.Name, $CatalogName
        $captionMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_Set_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $catalogs = $sqlDatabaseObject.FullTextCatalogs

                if ($Refresh.IsPresent)
                {
                    # Another connection can change the default during confirmation.
                    $catalogs.Refresh($true)
                }

                $catalog = $catalogs[$CatalogName]
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            if ($null -eq $catalog)
            {
                $errorMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_NotFound -f $CatalogName, $sqlDatabaseObject.Name
                $exception = New-Exception -Message $errorMessage
                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDDF0005' -ErrorCategory 'ObjectNotFound' -TargetObject $CatalogName
                $PSCmdlet.ThrowTerminatingError($errorRecord)
            }

            if ($catalog.IsDefault)
            {
                Write-Debug -Message ($script:localizedData.DatabaseDefaultFullTextCatalog_AlreadyCorrect -f $sqlDatabaseObject.Name, $CatalogName)
            }
            else
            {
                Write-Debug -Message ($script:localizedData.DatabaseDefaultFullTextCatalog_Updating -f $sqlDatabaseObject.Name, $CatalogName)

                try
                {
                    $sqlDatabaseObject.SetDefaultFullTextCatalog($CatalogName)
                }
                catch
                {
                    $errorMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_SetFailed -f $sqlDatabaseObject.Name, $CatalogName
                    $exception = New-Exception -Message $errorMessage -ErrorRecord $_
                    $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDDF0004' -ErrorCategory 'InvalidOperation' -TargetObject $sqlDatabaseObject
                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }

                if ($Refresh.IsPresent)
                {
                    try
                    {
                        # SMO sets the new flag but leaves the previous default cached.
                        $catalogs.Refresh($true)
                    }
                    catch
                    {
                        $errorMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_RefreshAfterSetFailed -f $sqlDatabaseObject.Name, $CatalogName
                        $exception = New-Exception -Message $errorMessage -ErrorRecord $_
                        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDDF0006' -ErrorCategory 'ReadError' -TargetObject $sqlDatabaseObject
                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }
                }

                Write-Debug -Message ($script:localizedData.DatabaseDefaultFullTextCatalog_Updated -f $sqlDatabaseObject.Name, $CatalogName)
            }

            if ($PassThru.IsPresent)
            {
                $sqlDatabaseObject
            }
        }
    }
}
