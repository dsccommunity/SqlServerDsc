<#
    .SYNOPSIS
        The SqlResource base have generic properties and methods for the class-based
        resources.

    .PARAMETER InstanceName
        The name of the _SQL Server_ instance to be configured. Default value is
        `'MSSQLSERVER'`.

    .PARAMETER ServerName
        The host name of the _SQL Server_ to be configured. Default value is the
        current computer name.

    .PARAMETER Credential
        Specifies the credential to use to connect to the _SQL Server_ instance.

        If parameter **Credential'* is not provided then the resource instance is
        run using the credential that runs the configuration.

    .PARAMETER Protocol
        Specifies the network protocol to use when connecting to the _SQL Server_
        instance. Valid values are `'tcp'` for TCP/IP, `'np'` for Named Pipes,
        and `'lpc'` for Shared Memory.

        If not specified, the connection will use the default protocol order
        configured on the client.

    .PARAMETER Port
        Specifies the TCP port number to use when connecting to the _SQL Server_
        instance. This parameter is only applicable when connecting via TCP/IP.

        If not specified for a named instance, the SQL Server Browser service
        will be used to determine the port. For default instances, port 1433
        is used by default.

    .PARAMETER Reasons
        Returns the reason a property is not in desired state.

    .NOTES
        The protocol values (`'tcp'`, `'np'`, `'lpc'`) are lowercase to match
        the SQL Server connection string prefix format, e.g.,
        `tcp:ServerName\Instance,Port`.
#>
class SqlResourceBase : ResourceBase
{
    <#
        Property for holding the server connection object.
        This should be an object of type [Microsoft.SqlServer.Management.Smo.Server]
        but using that type fails the build process currently.
        See issue https://github.com/dsccommunity/DscResource.DocGenerator/issues/121.
    #>
    hidden [System.Object] $SqlServerObject

    [DscProperty(Key)]
    [System.String]
    $InstanceName

    [DscProperty()]
    [System.String]
    $ServerName = (Get-ComputerName -ErrorAction 'Stop')

    [DscProperty()]
    [PSCredential]
    $Credential

    [DscProperty()]
    [ValidateSet('tcp', 'np', 'lpc')]
    [System.String]
    $Protocol

    [DscProperty()]
    [Nullable[System.UInt16]]
    $Port

    [DscProperty(NotConfigurable)]
    [SqlReason[]]
    $Reasons

    # Passing the module's base directory to the base constructor.
    SqlResourceBase () : base ($PSScriptRoot)
    {
        $this.SqlServerObject = $null

        <#
            These connection properties will not be enforced. Child classes
            should use += to append their own properties to this list.
        #>
        $this.ExcludeDscProperties = @(
            'ServerName'
            'InstanceName'
            'Credential'
            'Protocol'
            'Port'
        )
    }

    # Remove NewExportInstance(), AssertExportValue() and SRB0005-SRB0007
    # when the bundled DscResource.Base includes dsccommunity/DscResource.Base#55.
    hidden [ResourceBase] NewExportInstance([System.Collections.Hashtable] $properties)
    {
        $resourceType = $this.GetType()
        $instance = [System.Activator]::CreateInstance($resourceType)
        $exportable = @{}

        foreach ($property in $resourceType.GetProperties())
        {
            $attribute = [System.Attribute]::GetCustomAttribute($property, [DscProperty])

            if ($null -eq $attribute)
            {
                continue
            }

            # Clear credentials even if the constructor provided a default.
            if ($property.PropertyType -in @([PSCredential], [SecureString], [PSCredential[]], [SecureString[]]))
            {
                $instance.($property.Name) = $null
                continue
            }

            $exportable[$property.Name] = $attribute
        }

        foreach ($entry in $properties.GetEnumerator())
        {
            if (-not $exportable.ContainsKey($entry.Key))
            {
                $message = $this.localizedData.SqlResourceBase_InvalidExportProperty -f $entry.Key, $resourceType.Name
                New-ArgumentException -ArgumentName 'properties' -Message $message
            }

            # Check values before PowerShell can convert them to the destination type.
            $this.AssertExportValue($entry.Key, $entry.Value)
            $instance.($entry.Key) = $entry.Value
        }

        foreach ($name in $exportable.Keys)
        {
            $attribute = $exportable[$name]

            if ($name -eq 'Ensure' -and -not $properties.ContainsKey($name))
            {
                $instance.Ensure = [Ensure]::Present
            }
            elseif (($attribute.Key -or $attribute.Mandatory) -and $null -eq $properties[$name])
            {
                $message = $this.localizedData.SqlResourceBase_MissingExportProperty -f $name, $resourceType.Name
                New-InvalidDataException -ErrorId 'SRB0007' -Message $message
            }

            # Check constructor defaults and the values after type conversion.
            $this.AssertExportValue($name, $instance.$name)
        }

        return $instance
    }

    hidden [void] AssertExportValue([System.String] $name, [System.Object] $value)
    {
        foreach ($item in $value)
        {
            if ($item -is [PSCredential] -or $item -is [SecureString])
            {
                $message = $this.localizedData.SqlResourceBase_SensitiveExportValue -f $name, $this.GetType().Name
                New-InvalidDataException -ErrorId 'SRB0006' -Message $message
            }
        }
    }

    hidden [void] AssertExportFilter()
    {
        foreach ($property in $this.GetType().GetProperties())
        {
            $attribute = [System.Attribute]::GetCustomAttribute($property, [DscProperty])
            $name = $property.Name

            if ($null -eq $attribute -or $null -eq $this.$name -or $name -in @('Credential', 'Protocol', 'Port'))
            {
                continue
            }

            if ($attribute.Key -or $name -eq 'ServerName')
            {
                if ([System.String]::IsNullOrWhiteSpace($this.$name))
                {
                    $message = $this.localizedData.SqlResourceBase_BlankExportFilter -f $name
                    New-ArgumentException -ArgumentName $name -Message $message
                }

                continue
            }

            # A typed filter has this default even when the caller omits Ensure.
            if ($name -eq 'Ensure' -and $this.$name -eq [Ensure]::Present)
            {
                continue
            }

            $message = $this.localizedData.SqlResourceBase_UnsupportedExportFilter -f $name, $this.GetType().Name
            New-ArgumentException -ArgumentName $name -Message $message
        }
    }

    # Each resource selects safe properties in ExportFromServer(). Never return the filter or the connection.
    hidden [ResourceBase[]] ExportInstances([ResourceBase] $filteringInstance)
    {
        if ($null -eq $filteringInstance)
        {
            $filteringInstance = $this
        }
        else
        {
            $filteringInstance.AssertExportFilter()
        }

        $results = foreach ($target in $filteringInstance.GetExportTargets())
        {
            try
            {
                $server = $target.GetServerObject()
                $items = $filteringInstance.ExportFromServer($server)
                foreach ($properties in $items)
                {
                    $properties.InstanceName = $target.InstanceName
                    $properties.ServerName = $target.ServerName
                    $this.NewExportInstance($properties)
                }
            }
            catch
            {
                # Do not include the original error. SQL Server can include the login name.
                $message = $this.localizedData.SqlResourceBase_ExportFailed -f @(
                    $this.GetType().Name, $target.ServerName, $target.InstanceName
                )

                New-InvalidOperationException -Message $message
            }
        }

        return @($results)
    }

    # Keep connection inputs separate from the objects returned by Export().
    hidden [SqlResourceBase[]] GetExportTargets()
    {
        $instanceNames = @($this.InstanceName)
        if (-not $this.InstanceName)
        {
            if ($this.ServerName -ne (Get-ComputerName -ErrorAction 'Stop') -or $this.Port)
            {
                New-ArgumentException -ArgumentName 'InstanceName' -Message $this.localizedData.SqlResourceBase_ExportInstanceRequired
            }

            try
            {
                $instanceNames = Get-SqlDscInstalledInstance -ServiceType 'DatabaseEngine' -ErrorAction 'Stop' |
                    Select-Object -ExpandProperty InstanceName -ErrorAction 'Stop'
            }
            catch
            {
                New-InvalidOperationException -Message $this.localizedData.SqlResourceBase_DiscoveryFailed -ErrorRecord $_
            }
        }

        $targets = foreach ($targetName in $instanceNames)
        {
            $target = [SqlResourceBase]::new()
            $target.ServerName = $this.ServerName
            $target.InstanceName = $targetName
            $target.Port = $this.Port
            $target.Credential = $this.Credential

            if ($this.Protocol)
            {
                $target.Protocol = $this.Protocol
            }

            $target
        }

        return @($targets)
    }

    <#
        Returns and reuses the server connection object. If the server connection
        object does not exist a connection to the SQL Server instance will occur.

        This should return an object of type [Microsoft.SqlServer.Management.Smo.Server]
        but using that type fails the build process currently.
        See issue https://github.com/dsccommunity/DscResource.DocGenerator/issues/121.
    #>
    hidden [System.Object] GetServerObject()
    {
        if (-not $this.SqlServerObject)
        {
            $connectSqlDscDatabaseEngineParameters = @{
                ServerName   = $this.ServerName
                InstanceName = $this.InstanceName
                ErrorAction  = 'Stop'
            }

            if ($this.Credential)
            {
                $connectSqlDscDatabaseEngineParameters.Credential = $this.Credential
            }

            if ($this.Protocol)
            {
                $connectSqlDscDatabaseEngineParameters.Protocol = $this.Protocol
            }

            if ($this.Port)
            {
                $connectSqlDscDatabaseEngineParameters.Port = $this.Port
            }

            try
            {
                $this.SqlServerObject = Connect-SqlDscDatabaseEngine @connectSqlDscDatabaseEngineParameters
            }
            catch
            {
                $message = $this.localizedData.SqlResourceBase_ConnectionFailed -f @(
                    $this.GetType().Name,
                    $this.ServerName,
                    $this.InstanceName,
                    $_
                )
                $details = [System.Management.Automation.ErrorDetails]::new($message)

                if ($null -ne $_.ErrorDetails)
                {
                    $details.RecommendedAction = $_.ErrorDetails.RecommendedAction
                }

                $_.ErrorDetails = $details

                # Throw the updated record so PowerShell keeps its error details.
                throw $_
            }
        }

        return $this.SqlServerObject
    }
}
