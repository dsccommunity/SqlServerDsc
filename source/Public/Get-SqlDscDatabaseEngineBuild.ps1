<#
    .SYNOPSIS
        Gets the observed Database Engine build and servicing branch.

    .DESCRIPTION
        Reads the running build and update information from a SQL Server
        Database Engine instance. For a local Windows instance, reads
        its registration and service state before connecting. For a
        stopped service, reports the registered build if available.

    .PARAMETER InstanceName
        Specifies the name of a local instance. Defaults to MSSQLSERVER.

    .PARAMETER ServerObject
        Specifies a connected SQL Server Management Objects server.

    .EXAMPLE
        Get-SqlDscDatabaseEngineBuild

        Reports the build and servicing branch of the local default instance.

    .EXAMPLE
        Get-SqlDscDatabaseEngineBuild -InstanceName 'Sales'

        Reports the build and servicing branch of the local Sales instance.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Sales'
        $server | Get-SqlDscDatabaseEngineBuild

        Reads the build and update details through an existing connection.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Accepts a connected SQL Server server object.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Returns the instance state, build information and unavailable fields.

    .NOTES
        Version identifies the verified engine build. RegisteredVersion
        is an observation from the registry and can differ from Version.
#>
function Get-SqlDscDatabaseEngineBuild
{
    [CmdletBinding(DefaultParameterSetName = 'LocalInstance')]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(ParameterSetName = 'LocalInstance')]
        [ValidatePattern('^[\p{L}_][\p{L}\p{Nd}_$#@]{0,15}$')]
        [System.String]
        $InstanceName = 'MSSQLSERVER',

        [Parameter(Mandatory = $true, ParameterSetName = 'ConnectedServer', ValueFromPipeline = $true)]
        [ValidateNotNull()]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject
    )

    process
    {
        $result = [PSCustomObject] @{
            InstanceName           = $InstanceName
            InstanceId             = $null
            ServerName             = $null
            Status                 = 'Absent'
            ServiceStatus          = $null
            Version                = $null
            RegisteredVersion      = $null
            ProductLevel           = $null
            ProductUpdateLevel     = $null
            ProductUpdateReference = $null
            KB                     = $null
            BuildType              = $null
            ServicingBranch        = 'Unknown'
            IsClustered            = $null
            DataSource             = 'LocalRegistration'
            FieldSources           = @{}
            UnavailableFields      = @()
        }

        $connectionOpened = $false
        $connection = $ServerObject
        $operationError = $null

        try
        {
            if ($PSCmdlet.ParameterSetName -eq 'LocalInstance')
            {
                $result.ServerName = Get-ComputerName -ErrorAction 'Stop'
                $registration = Get-SqlDscInstalledInstance -InstanceName $InstanceName -ServiceType 'DatabaseEngine' -ErrorAction 'Stop'
                $result.FieldSources.ServerName = 'LocalComputer'
                $result.FieldSources.Status = 'LocalRegistration'

                if ($registration)
                {
                    $result.InstanceName = $registration.InstanceName
                    $result.InstanceId = $registration.InstanceId
                    $result.FieldSources.InstanceName = 'LocalRegistration'
                    $result.FieldSources.InstanceId = 'LocalRegistration'
                    $serviceName = if ($InstanceName -eq 'MSSQLSERVER')
                    {
                        'MSSQLSERVER'
                    }
                    else
                    {
                        'MSSQL${0}' -f $result.InstanceName
                    }

                    $service = Get-Service -Name $serviceName -ErrorAction 'Stop'
                    $result.ServiceStatus = [System.String] $service.Status
                    $result.FieldSources.ServiceStatus = 'ServiceControlManager'
                    $result.FieldSources.Status = 'ServiceControlManager'
                    $result.DataSource = 'LocalRegistrationAndService'
                    $result.Status = 'Unavailable'

                    if ($service.Status -eq 'Running')
                    {
                        # Shared memory establishes that the observed server is local.
                        $connectParameters = @{
                            ServerName   = $result.ServerName
                            InstanceName = $result.InstanceName
                            Protocol     = 'lpc'
                        }

                        $connection = Connect-SqlDscDatabaseEngine @connectParameters -ErrorAction 'Stop'
                        $connectionOpened = $true
                    }
                    elseif ($service.Status -eq 'Stopped')
                    {
                        $result.Status = 'Stopped'
                        $setupKey = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\{0}\Setup' -f $result.InstanceId
                        $registeredBuild = Get-RegistryPropertyValue -Path $setupKey -Name 'PatchLevel' -AllowMissing -ErrorAction 'Stop'
                        $parsedVersion = $null

                        if ([System.Version]::TryParse($registeredBuild, [ref] $parsedVersion) -and $parsedVersion.Revision -ge 0)
                        {
                            $result.RegisteredVersion = $parsedVersion
                            $result.FieldSources.RegisteredVersion = 'LocalRegistration'
                        }
                    }
                }
            }

            if ($null -ne $connection)
            {
                $result.DataSource = 'SmoAndServerProperty'
                $result.Status = 'Running'
                $result.ServerName = $connection.Name
                $result.InstanceName = if ($connection.InstanceName)
                {
                    $connection.InstanceName
                }
                else
                {
                    'MSSQLSERVER'
                }

                $engineVersion = $null
                if ([System.Version]::TryParse($connection.VersionString, [ref] $engineVersion) -and $engineVersion.Revision -ge 0)
                {
                    $result.Version = $engineVersion
                }

                $result.ProductLevel = $connection.ProductLevel
                $result.IsClustered = $connection.IsClustered
                foreach ($smoProperty in @('Status', 'ServerName', 'InstanceName', 'Version', 'ProductLevel', 'IsClustered'))
                {
                    $result.FieldSources[$smoProperty] = 'Smo'
                }

                # Some SMO versions omit ProductUpdateLevel. A CU security
                # release can report GDR in ProductBuildType on either branch.
                if ($connection.PSObject.Properties['ProductUpdateLevel'] -and $connection.ProductUpdateLevel)
                {
                    $result.ProductUpdateLevel = $connection.ProductUpdateLevel
                    $result.FieldSources.ProductUpdateLevel = 'Smo'
                }
                else
                {
                    $levelQuery = "SELECT SERVERPROPERTY('ProductUpdateLevel')"
                    $updateLevel = Invoke-SqlDscScalarQuery -ServerObject $connection -Query $levelQuery -ErrorAction 'Stop'
                    if ($updateLevel -is [System.String] -and $updateLevel)
                    {
                        $result.ProductUpdateLevel = $updateLevel
                        $result.FieldSources.ProductUpdateLevel = 'ServerProperty'
                    }
                }

                $buildType = Invoke-SqlDscScalarQuery -ServerObject $connection -Query "SELECT SERVERPROPERTY('ProductBuildType')" -ErrorAction 'Stop'
                $updateReference = Invoke-SqlDscScalarQuery -ServerObject $connection -Query "SELECT SERVERPROPERTY('ProductUpdateReference')" -ErrorAction 'Stop'

                if ($buildType -is [System.String] -and $buildType)
                {
                    $result.BuildType = $buildType
                    $result.FieldSources.BuildType = 'ServerProperty'
                }

                if ($updateReference -is [System.String] -and $updateReference)
                {
                    $result.ProductUpdateReference = $updateReference
                    $result.FieldSources.ProductUpdateReference = 'ServerProperty'
                }

                if ($result.ProductUpdateReference -match '^(?:KB)?([0-9]+)$')
                {
                    $result.KB = 'KB{0}' -f $Matches[1]
                    $result.FieldSources.KB = 'ServerProperty'
                }

                if ($null -ne $result.Version -and $result.Version.Major -ge 14 -and $result.ProductLevel -eq 'RTM')
                {
                    if ($result.ProductUpdateLevel -match '^CU[1-9][0-9]*$' -and
                        ($result.BuildType -eq 'GDR' -or -not $result.BuildType))
                    {
                        $result.ServicingBranch = 'CumulativeUpdate'
                    }
                    elseif (-not $result.ProductUpdateLevel -and $result.BuildType -eq 'GDR')
                    {
                        $result.ServicingBranch = 'Gdr'
                    }
                    elseif (-not ($result.ProductUpdateLevel -or $result.BuildType -or $result.ProductUpdateReference))
                    {
                        $result.ServicingBranch = 'Rtm'
                    }
                }

                if ($result.ServicingBranch -ne 'Unknown')
                {
                    $result.FieldSources.ServicingBranch = 'Inferred'
                }
            }
        }
        catch
        {
            $operationError = $_
        }
        finally
        {
            if ($connectionOpened)
            {
                try
                {
                    $connection.ConnectionContext.Disconnect()
                }
                catch
                {
                    if ($null -eq $operationError)
                    {
                        $operationError = $_
                    }
                    else
                    {
                        $message = $script:localizedData.Get_SqlDscDatabaseEngineBuild_DisconnectFailed -f $operationError.Exception.Message, $_.Exception.Message
                        $recommendedAction = if ($operationError.ErrorDetails)
                        {
                            $operationError.ErrorDetails.RecommendedAction
                        }

                        $operationError.ErrorDetails = [System.Management.Automation.ErrorDetails]::new($message)
                        $operationError.ErrorDetails.RecommendedAction = $recommendedAction
                    }
                }
            }
        }

        if ($null -ne $operationError)
        {
            $PSCmdlet.WriteError($operationError)

            return
        }

        $result.UnavailableFields = @(foreach ($property in $result.PSObject.Properties)
            {
                if ($null -eq $property.Value -or '' -eq $property.Value -or
                    ($property.Name -eq 'ServicingBranch' -and $property.Value -eq 'Unknown'))
                {
                    $property.Name
                }
            })

        return $result
    }
}
