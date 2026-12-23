<#
    .SYNOPSIS
        Returns server protocol information for a SQL Server instance.

    .DESCRIPTION
        Returns server protocol information for a SQL Server instance using
        SMO (SQL Server Management Objects). The command supports getting
        information for TcpIp, NamedPipes, and SharedMemory protocols.
        If no protocol is specified, all protocols are returned.

    .PARAMETER ServerName
        Specifies the name of the server where the SQL Server instance is running.
        Defaults to the local computer name.

    .PARAMETER InstanceName
        Specifies the name of the SQL Server instance for which to return protocol
        information.

    .PARAMETER ProtocolName
        Specifies the name of the network protocol to return information for.
        Valid values are 'TcpIp', 'NamedPipes', and 'SharedMemory'.
        If not specified, all protocols are returned.

    .PARAMETER ManagedComputerObject
        Specifies a managed computer object from which to retrieve server protocol
        information. This parameter accepts pipeline input from Get-SqlDscManagedComputer.

    .PARAMETER ManagedComputerInstanceObject
        Specifies a managed computer instance object from which to retrieve server
        protocol information. This parameter accepts pipeline input from
        Get-SqlDscManagedComputerInstance.

    .EXAMPLE
        Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER' -ProtocolName 'TcpIp'

        Returns TcpIp protocol information for the default SQL Server instance
        on the local computer.

    .EXAMPLE
        Get-SqlDscServerProtocol -ServerName 'MyServer' -InstanceName 'MyInstance' -ProtocolName 'NamedPipes'

        Returns NamedPipes protocol information for the MyInstance SQL Server
        instance on the MyServer computer.

    .EXAMPLE
        Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER'

        Returns all protocol information for the default SQL Server instance
        on the local computer.

    .EXAMPLE
        Get-SqlDscManagedComputer -ServerName 'MyServer' | Get-SqlDscServerProtocol -InstanceName 'MyInstance'

        Uses pipeline input from Get-SqlDscManagedComputer to retrieve all protocols
        for the specified instance.

    .EXAMPLE
        Get-SqlDscManagedComputerInstance -InstanceName 'MyInstance' | Get-SqlDscServerProtocol -ProtocolName 'TcpIp'

        Uses pipeline input from Get-SqlDscManagedComputerInstance to retrieve TcpIp
        protocol information.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer`

        A managed computer object can be piped to this command.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance`

        A server instance object can be piped to this command.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol`

        Returns server protocol objects from SMO (SQL Server Management Objects).
#>
function Get-SqlDscServerProtocol
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [CmdletBinding(DefaultParameterSetName = 'ByServerName')]
    [OutputType([Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol])]
    param
    (
        [Parameter(ParameterSetName = 'ByServerName')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ServerName,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByServerName')]
        [Parameter(Mandatory = $true, ParameterSetName = 'ByManagedComputerObject')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $InstanceName,

        [Parameter(ParameterSetName = 'ByServerName')]
        [Parameter(ParameterSetName = 'ByManagedComputerObject')]
        [Parameter(ParameterSetName = 'ByManagedComputerInstanceObject')]
        [ValidateSet('TcpIp', 'NamedPipes', 'SharedMemory')]
        [System.String]
        $ProtocolName,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'ByManagedComputerObject')]
        [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]
        $ManagedComputerObject,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'ByManagedComputerInstanceObject')]
        [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]
        $ManagedComputerInstanceObject
    )

    process
    {
        # Set default value for ServerName if not provided
        if (-not $PSBoundParameters.ContainsKey('ServerName'))
        {
            try
            {
                $ServerName = Get-ComputerName -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }
        }

        $hasProtocolName = $PSBoundParameters.ContainsKey('ProtocolName')

        if ($hasProtocolName)
        {
            Write-Verbose -Message (
                $script:localizedData.ServerProtocol_GetState -f $ProtocolName, $InstanceName, $ServerName
            )
        }
        else
        {
            Write-Verbose -Message (
                $script:localizedData.ServerProtocol_GetAllProtocols -f $InstanceName, $ServerName
            )
        }

        try
        {
            switch ($PSCmdlet.ParameterSetName)
            {
                'ByServerName'
                {
                    $serverInstance = Get-SqlDscManagedComputerInstance -ServerName $ServerName -InstanceName $InstanceName -ErrorAction 'Stop'
                }

                'ByManagedComputerObject'
                {
                    $serverInstance = $ManagedComputerObject | Get-SqlDscManagedComputerInstance -InstanceName $InstanceName -ErrorAction 'Stop'
                }

                'ByManagedComputerInstanceObject'
                {
                    $serverInstance = $ManagedComputerInstanceObject
                }
            }
        }
        catch
        {
            if ($PSCmdlet.ParameterSetName -eq 'ByServerName')
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            $PSCmdlet.WriteError($_)
            return
        }

        try
        {
            if ($hasProtocolName)
            {
                $protocolMappings = Get-SqlDscServerProtocolName -ProtocolName $ProtocolName -ErrorAction 'Stop'
            }
            else
            {
                $protocolMappings = Get-SqlDscServerProtocolName -All -ErrorAction 'Stop'
            }
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        $lookupError = $null

        # Call SMO accessors directly so that PowerShell preserves their exceptions.
        try
        {
            $serverProtocols = $null

            if ($null -ne $serverInstance)
            {
                $serverProtocols = $serverInstance.get_ServerProtocols()
            }

            if ($null -eq $serverProtocols)
            {
                $errorParameters = @{
                    Exception     = New-InvalidOperationException -Message $script:localizedData.Get_SqlDscServerProtocol_ProtocolsUnavailable -PassThru
                    ErrorId       = 'SqlServerProtocolCollectionUnavailable'
                    ErrorCategory = 'InvalidResult'
                    TargetObject  = $serverInstance
                }

                $lookupError = New-ErrorRecord @errorParameters
            }
            else
            {
                $matchedProtocols = @(
                    foreach ($protocolMapping in $protocolMappings)
                    {
                        $serverProtocolObject = $serverProtocols.get_Item($protocolMapping.ShortName)

                        if ($null -ne $serverProtocolObject)
                        {
                            $serverProtocolObject
                        }
                    }
                )
            }
        }
        catch
        {
            $lookupError = $_
        }

        if ($null -eq $lookupError -and $hasProtocolName -and $matchedProtocols.Count -eq 0)
        {
            $errorMessage = $script:localizedData.ServerProtocol_ProtocolNotFound -f $protocolMappings.DisplayName, $InstanceName, $serverInstance.Parent.Name
            $errorParameters = @{
                Exception     = New-InvalidOperationException -Message $errorMessage -PassThru
                ErrorId       = 'SqlServerProtocolNotFound'
                ErrorCategory = 'ObjectNotFound'
                TargetObject  = $ProtocolName
            }

            $lookupError = New-ErrorRecord @errorParameters
        }

        if ($null -ne $lookupError)
        {
            if ($PSCmdlet.ParameterSetName -eq 'ByServerName')
            {
                $PSCmdlet.ThrowTerminatingError($lookupError)
            }

            $PSCmdlet.WriteError($lookupError)
            return
        }

        foreach ($matchedProtocol in $matchedProtocols)
        {
            $matchedProtocol
        }
    }
}
