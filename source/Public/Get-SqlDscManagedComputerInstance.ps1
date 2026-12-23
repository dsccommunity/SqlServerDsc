<#
    .SYNOPSIS
        Returns managed computer server instance information.

    .DESCRIPTION
        Returns managed computer server instance information for a SQL Server instance
        using SMO (SQL Server Management Objects). The command can retrieve a specific
        instance or all instances on a managed computer.

    .PARAMETER ServerName
        Specifies the name of the server where the SQL Server instance is running.
        Defaults to the local computer name.

    .PARAMETER InstanceName
        Specifies the name of the SQL Server instance to retrieve.
        If not specified, all instances are returned.

    .PARAMETER ManagedComputerObject
        Specifies a managed computer object from which to retrieve server instances.
        This parameter accepts pipeline input from Get-SqlDscManagedComputer.

    .EXAMPLE
        Get-SqlDscManagedComputerInstance -InstanceName 'MSSQLSERVER'

        Returns the default SQL Server instance information from the local computer.

    .EXAMPLE
        Get-SqlDscManagedComputerInstance -ServerName 'MyServer' -InstanceName 'MyInstance'

        Returns the MyInstance SQL Server instance information from the MyServer computer.

    .EXAMPLE
        Get-SqlDscManagedComputerInstance -ServerName 'MyServer'

        Returns all SQL Server instances information from the MyServer computer.

    .EXAMPLE
        Get-SqlDscManagedComputer -ServerName 'MyServer' | Get-SqlDscManagedComputerInstance -InstanceName 'MyInstance'

        Uses pipeline input to retrieve a specific instance from a managed computer object.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer`

        A managed computer object can be piped to this command.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance`

        Returns server instance objects from SMO (SQL Server Management Objects).

    .NOTES
        This command uses SMO (SQL Server Management Objects) to retrieve server
        instance information from the specified managed computer.
#>
function Get-SqlDscManagedComputerInstance
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [CmdletBinding(DefaultParameterSetName = 'ByServerName')]
    [OutputType([Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance])]
    param
    (
        [Parameter(ParameterSetName = 'ByServerName')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ServerName = (Get-ComputerName -ErrorAction 'Stop'),

        [Parameter(ParameterSetName = 'ByServerName')]
        [Parameter(ParameterSetName = 'ByManagedComputerObject')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $InstanceName,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'ByManagedComputerObject')]
        [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]
        $ManagedComputerObject
    )

    process
    {
        if ($PSCmdlet.ParameterSetName -eq 'ByServerName')
        {
            Write-Verbose -Message (
                $script:localizedData.ManagedComputerInstance_GetFromServer -f $ServerName
            )

            try
            {
                $ManagedComputerObject = Get-SqlDscManagedComputer -ServerName $ServerName -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }
        }
        else
        {
            Write-Verbose -Message (
                $script:localizedData.ManagedComputerInstance_GetFromObject
            )
        }

        $hasInstanceName = $PSBoundParameters.ContainsKey('InstanceName')

        if ($hasInstanceName)
        {
            Write-Verbose -Message (
                $script:localizedData.ManagedComputerInstance_GetSpecificInstance -f $InstanceName
            )
        }
        else
        {
            Write-Verbose -Message (
                $script:localizedData.ManagedComputerInstance_GetAllInstances
            )
        }

        $lookupError = $null

        # Call SMO accessors directly so that PowerShell preserves their exceptions.
        try
        {
            $serverInstances = $null

            if ($null -ne $ManagedComputerObject)
            {
                $serverInstances = $ManagedComputerObject.get_ServerInstances()
            }

            if ($null -eq $serverInstances)
            {
                $message = $script:localizedData.Get_SqlDscManagedComputerInstance_InstancesUnavailable
                $errorParameters = @{
                    Exception     = New-InvalidOperationException -Message $message -PassThru
                    ErrorId       = 'GSDMCI0001'
                    ErrorCategory = 'InvalidResult'
                    TargetObject  = $ManagedComputerObject
                }

                $lookupError = New-ErrorRecord @errorParameters
            }
            elseif ($hasInstanceName)
            {
                $instanceResults = $serverInstances.get_Item($InstanceName)
            }
            else
            {
                $instanceResults = @(
                    foreach ($serverInstance in $serverInstances)
                    {
                        $serverInstance
                    }
                )
            }
        }
        catch
        {
            $lookupError = $_
        }

        if ($null -eq $lookupError -and $hasInstanceName -and $null -eq $instanceResults)
        {
            $errorMessage = $script:localizedData.ManagedComputerInstance_InstanceNotFound -f $InstanceName, $ManagedComputerObject.Name
            $errorParameters = @{
                Exception     = New-InvalidOperationException -Message $errorMessage -PassThru
                ErrorId       = 'SqlServerInstanceNotFound'
                ErrorCategory = 'ObjectNotFound'
                TargetObject  = $InstanceName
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

        return $instanceResults
    }
}
