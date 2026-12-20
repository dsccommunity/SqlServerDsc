<#
    .SYNOPSIS
        Sets the default full-text catalog for a database in a SQL Server Database Engine instance.

    .DESCRIPTION
        This command sets the default full-text catalog for a database in a SQL Server
        Database Engine instance. The catalog name must be a valid full-text catalog
        that exists in the database. The command uses the SetDefaultFullTextCatalog()
        method on the SMO Database object to set the default catalog.

        The command checks that the catalog exists before confirmation,
        including when you specify **WhatIf**. After confirmation, it
        refreshes the catalogs and checks the default. After a successful
        change, it refreshes the catalogs again to clear the previous
        default flag.

        If the refresh after a successful change fails, the command reports
        `SSDDF0006` and returns no object. The database change remains in
        effect. Use `Get-SqlDscDatabase -Refresh` to read the catalog flags again.

        To check the default, read the IsDefault property of the catalog in
        the FullTextCatalogs collection. The SMO DefaultFullTextCatalog
        property can return an empty name after a database refresh.

    .PARAMETER ServerObject
        Specifies current server connection object.

    .PARAMETER Name
        Specifies the name of the database to modify.

    .PARAMETER DatabaseObject
        Specifies the database object to modify (from Get-SqlDscDatabase).

    .PARAMETER Refresh
        Refreshes the server's database collection before the command gets the
        named database. Use this parameter with **ServerObject** and **Name**.
        This parameter controls only the initial database lookup.

    .PARAMETER CatalogName
        Specifies the name of the full-text catalog to set as the default for the database.

    .PARAMETER Force
        Specifies that the default full-text catalog should be modified without any confirmation.

    .PARAMETER PassThru
        Returns the database object with refreshed full-text catalog properties.
        This also applies if the specified catalog is already the default.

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
        $database = Set-SqlDscDatabaseDefaultFullTextCatalog -ServerObject $serverObject -Name 'MyDatabase' -CatalogName 'MyCatalog' -PassThru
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

        $catalogs = $sqlDatabaseObject.FullTextCatalogs

        # Report validation errors from the public command so the error ID includes its name.
        $callingCommand = $PSCmdlet
        $getValidatedCatalog = {
            param
            (
                [Parameter(Mandatory = $true)]
                [System.Boolean]
                $RefreshCatalogs
            )

            try
            {
                if ($RefreshCatalogs)
                {
                    $catalogs.Refresh($true)
                }

                $catalog = $catalogs[$CatalogName]
            }
            catch
            {
                $callingCommand.ThrowTerminatingError($_)
            }

            if ($null -eq $catalog)
            {
                $errorMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_NotFound -f $CatalogName, $sqlDatabaseObject.Name
                $exception = New-Exception -Message $errorMessage
                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDDF0005' -ErrorCategory 'ObjectNotFound' -TargetObject $CatalogName
                $callingCommand.ThrowTerminatingError($errorRecord)
            }

            return $catalog
        }

        # Get-SqlDscDatabase already requested a catalog refresh with Refresh.
        $null = & $getValidatedCatalog -RefreshCatalogs (-not $Refresh.IsPresent)

        $descriptionMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_Set_ShouldProcessVerboseDescription -f $sqlDatabaseObject.Name, $CatalogName, $sqlDatabaseObject.Parent.InstanceName
        $confirmationMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_Set_ShouldProcessVerboseWarning -f $sqlDatabaseObject.Name, $CatalogName
        $captionMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_Set_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            # Another connection can change the default during confirmation.
            $catalog = & $getValidatedCatalog -RefreshCatalogs $true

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

                Write-Debug -Message ($script:localizedData.DatabaseDefaultFullTextCatalog_Updated -f $sqlDatabaseObject.Name, $CatalogName)
            }

            if ($PassThru.IsPresent)
            {
                $sqlDatabaseObject
            }
        }
    }
}
