<#
    .SYNOPSIS
        Gets the filegroup or full-text catalog to set as the database default.

    .DESCRIPTION
        Checks that the requested object exists in the database. For a filegroup,
        also checks that the type matches the requested default.

    .PARAMETER DatabaseObject
        Specifies the database that contains the target.

    .PARAMETER FileGroupName
        Specifies the name of the filegroup.

    .PARAMETER FileGroupType
        Specifies the required filegroup type for row or FILESTREAM data.

    .PARAMETER CatalogName
        Specifies the name of the full-text catalog.

    .PARAMETER Refresh
        Refreshes the collection and its members before the lookup.

    .EXAMPLE
        Get-DatabaseDefaultTarget -DatabaseObject $database -FileGroupName 'Data' -FileGroupType 'RowsFileGroup'

        Gets the row filegroup named Data.

    .EXAMPLE
        Get-DatabaseDefaultTarget -DatabaseObject $database -CatalogName 'Documents' -Refresh

        Refreshes the full-text catalogs and gets the catalog named Documents.

    .INPUTS
        None.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.FileGroup`

        The requested filegroup.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.FullTextCatalog`

        The requested full-text catalog.
#>
function Get-DatabaseDefaultTarget
{
    [CmdletBinding()]
    [OutputType([Microsoft.SqlServer.Management.Smo.FileGroup], ParameterSetName = 'FileGroup')]
    [OutputType([Microsoft.SqlServer.Management.Smo.FullTextCatalog], ParameterSetName = 'FullTextCatalog')]
    param
    (
        [Parameter(Mandatory = $true)]
        [Microsoft.SqlServer.Management.Smo.Database]
        $DatabaseObject,

        [Parameter(Mandatory = $true, ParameterSetName = 'FileGroup')]
        [System.String]
        $FileGroupName,

        [Parameter(Mandatory = $true, ParameterSetName = 'FileGroup')]
        [ValidateSet('RowsFileGroup', 'FileStreamDataFileGroup')]
        [System.String]
        $FileGroupType,

        [Parameter(Mandatory = $true, ParameterSetName = 'FullTextCatalog')]
        [System.String]
        $CatalogName,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Refresh
    )

    $isFileGroup = $PSCmdlet.ParameterSetName -eq 'FileGroup'

    if ($isFileGroup)
    {
        $collection = $DatabaseObject.FileGroups
        $name = $FileGroupName
    }
    else
    {
        $collection = $DatabaseObject.FullTextCatalogs
        $name = $CatalogName
    }

    if ($Refresh.IsPresent)
    {
        try
        {
            $collection.Refresh($true)
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }

    $target = $collection[$name]

    if ($null -eq $target)
    {
        if ($isFileGroup)
        {
            $errorMessage = $script:localizedData.DatabaseDefaultFileGroup_NotFound -f $name, $DatabaseObject.Name
            $errorId = 'SSDDFG0010'
        }
        else
        {
            $errorMessage = $script:localizedData.DatabaseDefaultFullTextCatalog_NotFound -f $name, $DatabaseObject.Name
            $errorId = 'SSDDF0005'
        }

        $exception = New-Exception -Message $errorMessage
        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId $errorId -ErrorCategory 'ObjectNotFound' -TargetObject $name
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    # Both SMO filegroup setters can change either type of filegroup.
    if ($isFileGroup -and $target.FileGroupType -ne $FileGroupType)
    {
        $errorMessage = $script:localizedData.DatabaseDefaultFileGroup_WrongType -f $name, $DatabaseObject.Name, $FileGroupType
        $exception = New-Exception -Message $errorMessage
        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDDFG0009' -ErrorCategory 'InvalidArgument' -TargetObject $target
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    return $target
}
