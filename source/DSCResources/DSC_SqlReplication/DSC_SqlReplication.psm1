$script:sqlServerDscHelperModulePath = Join-Path -Path $PSScriptRoot -ChildPath '..\..\Modules\SqlServerDsc.Common'
$script:resourceHelperModulePath = Join-Path -Path $PSScriptRoot -ChildPath '..\..\Modules\DscResource.Common'

Import-Module -Name $script:sqlServerDscHelperModulePath
Import-Module -Name $script:resourceHelperModulePath

$script:localizedData = Get-LocalizedData -DefaultUICulture 'en-US'

<#
    .SYNOPSIS
        Returns the current state of the SQL Replication distributor or publisher.

    .PARAMETER InstanceName
        SQL Server instance name where replication distribution will be configured.

    .PARAMETER Ensure
        'Present' will configure replication, 'Absent' will disable replication.
        Default value is 'Present'.

    .PARAMETER DistributorMode
        'Local' - Instance will be configured as it's own distributor.
        'Remote' - Instance will be configure with remote distributor
        (remote distributor needs to be already configured for distribution).

    .PARAMETER AdminLinkCredentials
        AdminLink password to be used when setting up publisher distributor
        relationship.

    .PARAMETER DistributionDBName
        Distribution database name. If DistributionMode='Local' this will be created,
        if 'Remote' needs to match distribution database on remote distributor.
        Default value is 'distributor'.

    .PARAMETER RemoteDistributor
        SQL Server network name that will be used as distributor for local instance.
        Required if DistributionMode='Remote'.

    .PARAMETER WorkingDirectory
        Publisher working directory.

    .PARAMETER UseTrustedConnection
        Publisher security mode. Default value is $true.

    .PARAMETER UninstallWithForce
        Force flag for uninstall procedure. Default values is $true.
#>
function Get-TargetResource
{
    [CmdletBinding()]
    [OutputType([System.Collections.Hashtable])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName,

        [Parameter()]
        [ValidateSet('Present', 'Absent')]
        [System.String]
        $Ensure = 'Present',

        [Parameter(Mandatory = $true)]
        [ValidateSet('Local', 'Remote')]
        [System.String]
        $DistributorMode,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCredential]
        $AdminLinkCredentials,

        [Parameter()]
        [System.String]
        $DistributionDBName = 'distribution',

        [Parameter()]
        [System.String]
        $RemoteDistributor,

        [Parameter(Mandatory = $true)]
        [System.String]
        $WorkingDirectory,

        [Parameter()]
        [System.Boolean]
        $UseTrustedConnection = $true,

        [Parameter()]
        [System.Boolean]
        $UninstallWithForce = $true
    )

    Write-Verbose -Message (
        $script:localizedData.GetCurrentState -f $InstanceName
    )

    Import-SqlDscPreferredModule

    $sqlMajorVersion = Get-SqlInstanceMajorVersion -InstanceName $InstanceName
    $localSqlName = Get-SqlLocalServerName -InstanceName $InstanceName

    $localServerConnection = New-ServerConnection -SqlMajorVersion $sqlMajorVersion -SqlServerName $localSqlName
    $localReplicationServer = New-ReplicationServer -SqlMajorVersion $sqlMajorVersion -ServerConnection $localServerConnection

    $currentEnsure = 'Present'
    $currentDistributorMode = $null
    $currentDistributionDBName = $null
    $currentRemoteDistributor = $null
    $currentWorkingDirectory = $null

    if ($localReplicationServer.IsDistributor -eq $true)
    {
        $currentDistributorMode = 'Local'
    }
    elseif ($localReplicationServer.IsPublisher -eq $true)
    {
        $currentDistributorMode = 'Remote'
    }
    else
    {
        $currentEnsure = 'Absent'
    }

    if ($currentEnsure -eq 'Present')
    {
        Write-Verbose -Message (
            $script:localizedData.DistributorMode -f $DistributorMode, $InstanceName
        )

        $currentDistributionDBName = $localReplicationServer.DistributionDatabase
        $currentRemoteDistributor = $localReplicationServer.DistributionServer
        $currentWorkingDirectory = $localReplicationServer.WorkingDirectory
    }
    else
    {
        Write-Verbose -Message (
            $script:localizedData.NoDistributorMode -f $InstanceName
        )
    }

    $returnValue = @{
        InstanceName       = $InstanceName
        Ensure             = $currentEnsure
        DistributorMode    = $currentDistributorMode
        DistributionDBName = $currentDistributionDBName
        RemoteDistributor  = $currentRemoteDistributor
        WorkingDirectory   = $currentWorkingDirectory
    }

    return $returnValue
}

<#
    .SYNOPSIS
        Set the desired state of the SQL Replication distributor or publisher.

    .PARAMETER InstanceName
        SQL Server instance name where replication distribution will be configured.

    .PARAMETER Ensure
        'Present' will configure replication, 'Absent' will disable replication.
        Default value is 'Present'.

    .PARAMETER DistributorMode
        'Local' - Instance will be configured as it's own distributor.
        'Remote' - Instance will be configure with remote distributor
        (remote distributor needs to be already configured for distribution).

    .PARAMETER AdminLinkCredentials
        AdminLink password to be used when setting up publisher distributor
        relationship.

    .PARAMETER DistributionDBName
        Distribution database name. If DistributionMode='Local' this will be created,
        if 'Remote' needs to match distribution database on remote distributor.
        Default value is 'distributor'.

    .PARAMETER RemoteDistributor
        SQL Server network name that will be used as distributor for local instance.
        Required if DistributionMode='Remote'.

    .PARAMETER WorkingDirectory
        Publisher working directory.

    .PARAMETER UseTrustedConnection
        Publisher security mode. Default value is $true.

    .PARAMETER UninstallWithForce
        Force flag for uninstall procedure. Default values is $true.
#>
function Set-TargetResource
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName,

        [Parameter()]
        [ValidateSet('Present', 'Absent')]
        [System.String]
        $Ensure = 'Present',

        [Parameter(Mandatory = $true)]
        [ValidateSet('Local', 'Remote')]
        [System.String]
        $DistributorMode,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCredential]
        $AdminLinkCredentials,

        [Parameter()]
        [System.String]
        $DistributionDBName = 'distribution',

        [Parameter()]
        [System.String]
        $RemoteDistributor,

        [Parameter(Mandatory = $true)]
        [System.String]
        $WorkingDirectory,

        [Parameter()]
        [System.Boolean]
        $UseTrustedConnection = $true,

        [Parameter()]
        [System.Boolean]
        $UninstallWithForce = $true
    )

    Import-SqlDscPreferredModule

    if (($DistributorMode -eq 'Remote') -and (-not $RemoteDistributor))
    {
        $errorMessage = $script:localizedData.NoRemoteDistributor
        New-ArgumentException -ArgumentName 'RemoteDistributor' -Message $errorMessage
    }

    $sqlMajorVersion = Get-SqlInstanceMajorVersion -InstanceName $InstanceName
    $localSqlName = Get-SqlLocalServerName -InstanceName $InstanceName

    $localServerConnection = New-ServerConnection -SqlMajorVersion $sqlMajorVersion -SqlServerName $localSqlName
    $localReplicationServer = New-ReplicationServer -SqlMajorVersion $sqlMajorVersion -ServerConnection $localServerConnection

    if ($Ensure -eq 'Present')
    {
        if ($DistributorMode -eq 'Local' -and $localReplicationServer.IsDistributor -eq $false)
        {
            Write-Verbose -Message (
                $script:localizedData.ConfigureLocalDistributor
            )

            Wait-SqlReplicationAgent -ServerConnection $localServerConnection

            $distributionDB = New-DistributionDatabase `
                -SqlMajorVersion $sqlMajorVersion `
                -DistributionDBName $DistributionDBName `
                -ServerConnection $localServerConnection

            Install-LocalDistributor `
                -ReplicationServer $localReplicationServer `
                -AdminLinkCredentials $AdminLinkCredentials `
                -DistributionDB $distributionDB

            Register-DistributorPublisher `
                -SqlMajorVersion $sqlMajorVersion `
                -PublisherName $localSqlName `
                -ServerConnection $localServerConnection `
                -DistributionDBName $DistributionDBName `
                -WorkingDirectory $WorkingDirectory `
                -UseTrustedConnection $UseTrustedConnection
        }

        if ($DistributorMode -eq 'Remote' -and $localReplicationServer.IsPublisher -eq $false)
        {
            Write-Verbose -Message (
                $script:localizedData.ConfigureRemoteDistributor
            )

            $remoteConnection = New-ServerConnection -SqlMajorVersion $sqlMajorVersion -SqlServerName $RemoteDistributor

            # Both instances must be ready before publisher registration mutates either side.
            Wait-SqlReplicationAgent -ServerConnection $localServerConnection
            Wait-SqlReplicationAgent -ServerConnection $remoteConnection

            Register-DistributorPublisher `
                -SqlMajorVersion $sqlMajorVersion `
                -PublisherName $localSqlName `
                -ServerConnection $remoteConnection `
                -DistributionDBName $DistributionDBName `
                -WorkingDirectory $WorkingDirectory `
                -UseTrustedConnection $UseTrustedConnection

            Install-RemoteDistributor `
                -ReplicationServer $localReplicationServer `
                -RemoteDistributor $RemoteDistributor `
                -AdminLinkCredentials $AdminLinkCredentials `
                -InstanceName $InstanceName
        }
    }
    else #'Absent'
    {
        if ($localReplicationServer.IsDistributor -eq $true -or $localReplicationServer.IsPublisher -eq $true)
        {
            Write-Verbose -Message (
                $script:localizedData.RemoveDistributor
            )

            Uninstall-Distributor -ReplicationServer $localReplicationServer -UninstallWithForce $UninstallWithForce
        }
        else
        {
            Write-Verbose -Message (
                $script:localizedData.NoDistributorMode -f $InstanceName
            )
        }
    }
}

<#
    .SYNOPSIS
        Determines the current state of the SQL Replication distributor or publisher.

    .PARAMETER InstanceName
        SQL Server instance name where replication distribution will be configured.

    .PARAMETER Ensure
        'Present' will configure replication, 'Absent' will disable replication.
        Default value is 'Present'.

    .PARAMETER DistributorMode
        'Local' - Instance will be configured as it's own distributor.
        'Remote' - Instance will be configure with remote distributor
        (remote distributor needs to be already configured for distribution).

    .PARAMETER AdminLinkCredentials
        AdminLink password to be used when setting up publisher distributor
        relationship.

    .PARAMETER DistributionDBName
        Distribution database name. If DistributionMode='Local' this will be created,
        if 'Remote' needs to match distribution database on remote distributor.
        Default value is 'distributor'.

    .PARAMETER RemoteDistributor
        SQL Server network name that will be used as distributor for local instance.
        Required if DistributionMode='Remote'.

    .PARAMETER WorkingDirectory
        Publisher working directory.

    .PARAMETER UseTrustedConnection
        Publisher security mode. Default value is $true.

    .PARAMETER UninstallWithForce
        Force flag for uninstall procedure. Default values is $true.
#>
function Test-TargetResource
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('SqlServerDsc.AnalyzerRules\Measure-CommandsNeededToLoadSMO', '', Justification = 'It is imported in Get-TargetResource, also this resource explicitly loads assemblies from the GAC. This is being tracked in issue https://github.com/dsccommunity/SqlServerDsc/issues/1352')]
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName,

        [Parameter()]
        [ValidateSet('Present', 'Absent')]
        [System.String]
        $Ensure = 'Present',

        [Parameter(Mandatory = $true)]
        [ValidateSet('Local', 'Remote')]
        [System.String]
        $DistributorMode,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCredential]
        $AdminLinkCredentials,

        [Parameter()]
        [System.String]
        $DistributionDBName = 'distribution',

        [Parameter()]
        [System.String]
        $RemoteDistributor,

        [Parameter(Mandatory = $true)]
        [System.String]
        $WorkingDirectory,

        [Parameter()]
        [System.Boolean]
        $UseTrustedConnection = $true,

        [Parameter()]
        [System.Boolean]
        $UninstallWithForce = $true
    )

    Write-Verbose -Message (
        $script:localizedData.TestingConfiguration
    )

    $result = $false
    $state = Get-TargetResource @PSBoundParameters

    if ($Ensure -eq 'Absent' -and $state.Ensure -eq 'Absent')
    {
        $result = $true
    }
    elseif ($Ensure -eq 'Present' -and $state.Ensure -eq 'Present' -and $state.DistributorMode -eq $DistributorMode)
    {
        $result = $true
    }

    return $result
}

<#
    .SYNOPSIS
        Initiates and returns a new server connection.

    .PARAMETER SqlMajorVersion
        Specifies the major version of the Sql Server instance.

    .PARAMETER SqlServerName
        SQL Server instance name to connect to.
#>
function New-ServerConnection
{
    [CmdletBinding()]
    [OutputType([System.Object])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $SqlMajorVersion,

        [Parameter(Mandatory = $true)]
        [System.String]
        $SqlServerName
    )

    if ($SqlMajorVersion -in @(16, 17) -and (Get-SqlDscPreferredModule -ErrorAction 'Stop').Name -eq 'SQLPS')
    {
        # RMO requires a different ConnectionInfo identity from the one SQLPS loads.
        try
        {
            $replicationAssembly = Get-RmoAssembly -SqlMajorVersion $SqlMajorVersion -ErrorAction 'Stop'
            $requiredAssembly = $replicationAssembly.GetReferencedAssemblies() |
                Where-Object -Property Name -EQ 'Microsoft.SqlServer.ConnectionInfo'
            $programFiles = [System.Environment]::GetFolderPath('ProgramFiles')
            $relativePath = "Microsoft SQL Server\${SqlMajorVersion}0\COM\Microsoft.SqlServer.ConnectionInfo.dll"
            $assemblyPath = Join-Path -Path $programFiles -ChildPath $relativePath -ErrorAction 'Stop'
            $assemblyName = [System.Reflection.AssemblyName]::GetAssemblyName($assemblyPath)
        }
        catch
        {
            New-InvalidOperationException -Message ($script:localizedData.FailedInFunction -f $MyInvocation.MyCommand.Name) -ErrorRecord $_
        }

        if ($assemblyName.FullName -ne $requiredAssembly.FullName)
        {
            New-InvalidOperationException -Message ($script:localizedData.ConnectionInfoMismatch -f $assemblyPath, $requiredAssembly.FullName)
        }

        try
        {
            $connectionAssembly = [System.Reflection.Assembly]::LoadFrom($assemblyPath)
            $connectionType = $connectionAssembly.GetType('Microsoft.SqlServer.Management.Common.ServerConnection', $true)
            $serverConnection = [System.Activator]::CreateInstance($connectionType, [System.Object[]] @($SqlServerName))
        }
        catch
        {
            New-InvalidOperationException -Message ($script:localizedData.FailedInFunction -f $MyInvocation.MyCommand.Name) -ErrorRecord $_
        }
    }
    elseif ($SqlMajorVersion -in @(16, 17))
    {
        <#
            For SQL Server 2022 the object must be created with New-Object and
            also requires the module SqlServer v22 (minimum v22.0.49-preview).
        #>
        $serverConnection = New-Object -TypeName 'Microsoft.SqlServer.Management.Common.ServerConnection' -ArgumentList $SqlServerName
    }
    else
    {
        <#
            SQL Server 2016, 2017, and 2019 must use the assembly in the GAC. If the
            method for SQL Server 2022 is used it throws the error:

            Cannot find an overload for "ReplicationServer" and the argument count: "1".
                + CategoryInfo          : InvalidOperation: (:) [], CimException
                + FullyQualifiedErrorId : ConstructorInvokedThrowException,Microsoft.PowerShell.Commands.NewObjectCommand
                + PSComputerName        : localhost
        #>
        $connInfo = Get-ConnectionInfoAssembly -SqlMajorVersion $SqlMajorVersion
        $serverConnection = New-Object -TypeName $connInfo.GetType('Microsoft.SqlServer.Management.Common.ServerConnection') -ArgumentList $SqlServerName
    }

    return $serverConnection
}

<#
    .SYNOPSIS
        Initiates and returns a new server connection.

    .PARAMETER SqlMajorVersion
        Specifies the major version of the Sql Server instance.

    .PARAMETER ServerConnection
        SQL Server instance to connect to.
#>
function New-ReplicationServer
{
    [CmdletBinding()]
    [OutputType([System.Object])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $SqlMajorVersion,

        [Parameter(Mandatory = $true)]
        [System.Object]
        $ServerConnection
    )

    $rmo = Get-RmoAssembly -SqlMajorVersion $SqlMajorVersion
    try
    {
        $localReplicationServer = New-Object $rmo.GetType('Microsoft.SqlServer.Replication.ReplicationServer') $ServerConnection -ErrorAction 'Stop'
    }
    catch
    {
        New-InvalidOperationException -Message ($script:localizedData.FailedInFunction -f $MyInvocation.MyCommand.Name) -ErrorRecord $_
    }

    return $localReplicationServer;
}

<#
    .SYNOPSIS
        Initiates and returns a new distribution database object.

    .PARAMETER SqlMajorVersion
        Specifies the major version of the Sql Server instance.

    .PARAMETER DistributionDBName
        Specifies the distribution database name.

    .PARAMETER ServerConnection
        SQL Server instance to connect to.
#>
function New-DistributionDatabase
{
    [CmdletBinding()]
    [OutputType([System.Object])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $SqlMajorVersion,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DistributionDBName,

        [Parameter(Mandatory = $true)]
        [System.Object]
        $ServerConnection
    )

    $rmo = Get-RmoAssembly -SqlMajorVersion $SqlMajorVersion

    Write-Verbose -Message (
        $script:localizedData.CreateDistributionDatabase -f $DistributionDBName
    )

    $distributionDB = New-Object $rmo.GetType('Microsoft.SqlServer.Replication.DistributionDatabase') $DistributionDBName, $ServerConnection

    return $distributionDB
}

<#
    .SYNOPSIS
        Initiates and returns a new distribution publisher object.

    .PARAMETER SqlMajorVersion
        Specifies the major version of the Sql Server instance.

    .PARAMETER PublisherName
        Specifies the name of the publisher.

    .PARAMETER ServerConnection
        SQL Server instance to connect to.
#>
function New-DistributionPublisher
{
    [CmdletBinding()]
    [OutputType([System.Object])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $SqlMajorVersion,

        [Parameter(Mandatory = $true)]
        [System.String]
        $PublisherName,

        [Parameter(Mandatory = $true)]
        [System.Object]
        $ServerConnection
    )

    $rmo = Get-RmoAssembly -SqlMajorVersion $SqlMajorVersion

    try
    {
        $distributorPublisher = New-object $rmo.GetType('Microsoft.SqlServer.Replication.DistributionPublisher') $PublisherName, $ServerConnection
    }
    catch
    {
        $errorMessage = $script:localizedData.FailedInFunction -f 'New-DistributionPublisher'

        New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
    }

    return $distributorPublisher
}

<#
    .SYNOPSIS
        Installs a remote distributor.

    .PARAMETER ReplicationServer
        Specifies the replication server object from the cmdlet New-ReplicationServer.

    .PARAMETER RemoteDistributor
        Specifies the name of the remote distributor.

    .PARAMETER AdminLinkCredentials
        AdminLink password to be used when setting up publisher distributor
        relationship.

    .PARAMETER InstanceName
        SQL Server instance name where replication distribution will be configured.
#>
function Install-RemoteDistributor
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Object]
        $ReplicationServer,

        [Parameter(Mandatory = $true)]
        [System.String]
        $RemoteDistributor,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCredential]
        $AdminLinkCredentials,

        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName
    )

    Write-Verbose -Message (
        $script:localizedData.InstallRemoteDistributor -f $RemoteDistributor
    )

    $serverObject = Connect-SqlDscDatabaseEngine -InstanceName $InstanceName -ErrorAction 'Stop'

    $sqlMajorVersion = $serverObject.VersionMajor

    # cSpell:ignore sp_adddistributor
    if ($sqlMajorVersion -eq 17)
    {
        $clearTextPassword = $AdminLinkCredentials.GetNetworkCredential().Password

        <#
            Escape single quotes by doubling them for T-SQL string literals.
            This prevents SQL injection and ensures the escaped value matches
            what appears in the final query for proper redaction.

            TODO: When this resource is converted to a class-based resource
                  we need to convert to escaped string for the redaction as well,
                  replace this inline logic with the private function:
                  $escapedPassword = ConvertTo-SqlString -Text $clearTextPassword
        #>
        $escapedPassword = $clearTextPassword -replace "'", "''"

        <#
            Need to execute stored procedure sp_adddistributor for SQL Server 2025.
            Workaround for issue: https://github.com/dsccommunity/SqlServerDsc/pull/2435#issuecomment-3796616952

            TODO: Should support encrypted connection in the future, then we could
                  probably go back to using InstallDistributor() instead of calling
                  the stored procedure, another option is to move to stored procedures
                  for all of the Replication logic, for all SQL Server versions.
        #>

        <#
            Escape arguments for the T-SQL query to prevent SQL injection.

            TODO: When this resource is converted to a class-based resource,
                  replace this inline logic with the private function:
                  $unescapedQuery = "EXECUTE sys.sp_adddistributor @distributor = N'${0}', @password = N'${1}', @encrypt_distributor_connection = 'optional', @trust_distributor_certificate = 'yes';"
                  $query = ConvertTo-EscapedQueryString -Query $unescapedQuery -Argument $RemoteDistributor, $clearTextPassword
        #>
        $escapedRemoteDistributor = $RemoteDistributor -replace "'", "''"
        $query = "EXECUTE sys.sp_adddistributor @distributor = N'$escapedRemoteDistributor', @password = N'$escapedPassword', @encrypt_distributor_connection = 'optional', @trust_distributor_certificate = 'yes';"

        # TODO: This need to pass a credential in the future, now connects using the one resource is run as.
        Invoke-SqlDscQuery -ServerObject $serverObject -DatabaseName 'master' -Query $query -RedactText $escapedPassword -Force -ErrorAction 'Stop'
    }
    else
    {
        try
        {
            $ReplicationServer.InstallDistributor($RemoteDistributor, $AdminLinkCredentials.Password)
        }
        catch
        {
            $errorMessage = $script:localizedData.FailedInFunction -f 'Install-RemoteDistributor'

            New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
        }
    }
}

<#
    .SYNOPSIS
        Installs a local distributor.

    .PARAMETER ReplicationServer
        Specifies the replication server object from the cmdlet New-ReplicationServer.

    .PARAMETER DistributionDB
        Specifies the name of the distributor database.

    .PARAMETER AdminLinkCredentials
        AdminLink password to be used when setting up publisher distributor
        relationship.
#>
function Install-LocalDistributor
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Object]
        $ReplicationServer,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCredential]
        $AdminLinkCredentials,

        [Parameter(Mandatory = $true)]
        [System.Object]
        $DistributionDB
    )

    Write-Verbose -Message (
        $script:localizedData.InstallLocalDistributor
    )

    try
    {
        $ReplicationServer.InstallDistributor($AdminLinkCredentials.Password, $DistributionDB)
    }
    catch
    {
        $errorMessage = $script:localizedData.FailedInFunction -f 'Install-LocalDistributor'

        New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
    }
}

<#
    .SYNOPSIS
        Uninstalls a distributor.

    .PARAMETER ReplicationServer
        Specifies the replication server object from the cmdlet New-ReplicationServer.

    .PARAMETER UninstallWithForce
        Force flag for uninstall procedure. Default values is $true.
#>
function Uninstall-Distributor
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Object]
        $ReplicationServer,

        [Parameter(Mandatory = $true)]
        [System.Boolean]
        $UninstallWithForce
    )

    Write-Verbose -Message (
        $script:localizedData.UninstallDistributor
    )

    try
    {
        $ReplicationServer.UninstallDistributor($UninstallWithForce)
    }
    catch
    {
        $errorMessage = $script:localizedData.FailedInFunction -f 'Uninstall-Distributor'

        New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
    }
}

<#
    .SYNOPSIS
        Registers a distribution publisher.

    .PARAMETER SqlMajorVersion
        Specifies the major version of the Sql Server instance.

    .PARAMETER PublisherName
        Specifies the name of the publisher.

    .PARAMETER ServerConnection
        SQL Server instance to connect to.

    .PARAMETER DistributionDBName
        Specifies the distribution database name.

    .PARAMETER WorkingDirectory
        Publisher working directory.

    .PARAMETER UseTrustedConnection
        Publisher security mode. Default value is $true.
#>
function Register-DistributorPublisher
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $SqlMajorVersion,

        [Parameter(Mandatory = $true)]
        [System.String]
        $PublisherName,

        [Parameter(Mandatory = $true)]
        [System.Object]
        $ServerConnection,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DistributionDBName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $WorkingDirectory,

        [Parameter(Mandatory = $true)]
        [System.Boolean]
        $UseTrustedConnection
    )

    Write-Verbose -Message (
        $script:localizedData.CreateDistributorPublisher -f $PublisherName, $ServerConnection.ServerInstance
    )

    $distributorPublisher = New-DistributionPublisher `
        -SqlMajorVersion $SqlMajorVersion `
        -PublisherName $PublisherName `
        -ServerConnection $ServerConnection

    $distributorPublisher.DistributionDatabase = $DistributionDBName
    $distributorPublisher.WorkingDirectory = $WorkingDirectory
    $distributorPublisher.PublisherSecurity.WindowsAuthentication = $UseTrustedConnection

    try
    {
        $distributorPublisher.Create()
    }
    catch
    {
        $errorMessage = $script:localizedData.FailedInFunction -f 'Register-DistributorPublisher'

        New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
    }
}

<#
    .SYNOPSIS
        Returns a reference to the ConnectionInfo assembly.

    .DESCRIPTION
        Returns a reference to the ConnectionInfo assembly.

    .PARAMETER SqlMajorVersion
        Specifies the major version of the SQL Server instance, e.g. '14'.

    .OUTPUTS
        [System.Reflection.Assembly]

        Returns a reference to the ConnectionInfo assembly.

    .EXAMPLE
        Get-ConnectionInfoAssembly -SqlMajorVersion '14'

    .NOTES
        This should normally work using Import-Module and New-Object instead of
        using the method [System.Reflection.Assembly]::Load(). But due to a
        missing assembly in the module SqlServer ('Microsoft.SqlServer.Rmo') we
        cannot use this:

        Import-Module SqlServer
        $connectionInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Common.ServerConnection' -ArgumentList @('TestClu01a\SQL2014')
        # Missing assembly 'Microsoft.SqlServer.Rmo' in module SqlServer prevents this call from working.
        $replication = New-Object -TypeName 'Microsoft.SqlServer.Replication.ReplicationServer' -ArgumentList @($connectionInfo)
#>
function Get-ConnectionInfoAssembly
{
    [CmdletBinding()]
    [OutputType([System.Reflection.Assembly])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $SqlMajorVersion
    )

    $connectionInfo = Import-Assembly -Name "Microsoft.SqlServer.ConnectionInfo, Version=$SqlMajorVersion.0.0.0, Culture=neutral, PublicKeyToken=89845dcd8080cc91"

    return $connectionInfo
}

<#
    .SYNOPSIS
        Returns a reference to the RMO assembly.

    .DESCRIPTION
        Returns a reference to the RMO assembly.

    .PARAMETER SqlMajorVersion
        Specifies the major version of the SQL Server instance, e.g. '14'.

    .OUTPUTS
        [System.Reflection.Assembly]

        Returns a reference to the RMO assembly.

    .EXAMPLE
        Get-RmoAssembly -SqlMajorVersion '14'

    .NOTES
        This should normally work using Import-Module and New-Object instead of
        using the method [System.Reflection.Assembly]::Load(). But due to a
        missing assembly in the module SqlServer ('Microsoft.SqlServer.Rmo') we
        cannot use this:

        Import-Module SqlServer
        $connectionInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Common.ServerConnection' -ArgumentList @('TestClu01a\SQL2014')
        # Missing assembly 'Microsoft.SqlServer.Rmo' in module SqlServer prevents this call from working.
        # Tracked in issue https://github.com/microsoft/sqlmanagementobjects/issues/59.
        $replication = New-Object -TypeName 'Microsoft.SqlServer.Replication.ReplicationServer' -ArgumentList @($connectionInfo)
#>
function Get-RmoAssembly
{
    [CmdletBinding()]
    [OutputType([System.Reflection.Assembly])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $SqlMajorVersion
    )

    $rmo = Import-Assembly -Name "Microsoft.SqlServer.Rmo, Version=$SqlMajorVersion.0.0.0, Culture=neutral, PublicKeyToken=89845dcd8080cc91"

    return $rmo
}

<#
    .SYNOPSIS
        Returns the service name to connect to.

    .PARAMETER InstanceName
        Specifies the instance name.
#>
function Get-SqlLocalServerName
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName
    )

    if ($InstanceName -eq 'MSSQLSERVER')
    {
        return Get-ComputerName
    }
    else
    {
        return "$(Get-ComputerName)\$InstanceName"
    }
}

<#
    .SYNOPSIS
        Waits for SQL Agent application readiness on an existing replication connection.

    .DESCRIPTION
        Checks current SQL Agent service status and startup state through the
        supplied replication connection. Polls startup observations only; SQL
        inspection errors propagate without retrying replication operations.

    .PARAMETER ServerConnection
        Existing RMO connection using the resource execution identity.

    .PARAMETER TimeoutSeconds
        Polling budget. An in-flight SQL operation can exceed the polling deadline.

    .PARAMETER PollIntervalSeconds
        Delay between observations, capped to the remaining polling budget.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .EXAMPLE
        Wait-SqlReplicationAgent -ServerConnection $localServerConnection

        Waits for Agent readiness using the existing resource connection.
#>
function Wait-SqlReplicationAgent
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Object]
        $ServerConnection,

        [Parameter()]
        [ValidateRange(0.001, 3600)]
        [System.Double]
        $TimeoutSeconds = 120,

        [Parameter()]
        [ValidateRange(0.001, 60)]
        [System.Double]
        $PollIntervalSeconds = 2
    )

    $query = @'
DECLARE @Agent TABLE (ServiceStatus int);
INSERT INTO @Agent (ServiceStatus)
SELECT [status]
FROM master.sys.dm_server_services
WHERE LOWER([filename]) LIKE N'%\sqlagent.exe%';

DECLARE @AgentXpsEnabled int = (
    SELECT CONVERT(int, [value_in_use])
    FROM master.sys.configurations
    WHERE [name] = N'Agent XPs'
);
DECLARE @IsStarting int = NULL;
IF (SELECT COUNT(*) FROM @Agent) = 1
    AND EXISTS (SELECT 1 FROM @Agent WHERE ServiceStatus = 4)
    AND @AgentXpsEnabled = 1
BEGIN
    EXECUTE master.dbo.xp_sqlagent_is_starting @IsStarting OUTPUT;
END;
SELECT ServiceStatus, @AgentXpsEnabled AS AgentXpsEnabled, @IsStarting AS IsStarting
FROM @Agent;
'@

    $timer = [System.Diagnostics.Stopwatch]::StartNew()
    $originalTimeout = $ServerConnection.StatementTimeout
    $lastObservation = $script:localizedData.AgentNotObserved

    try
    {
        while ($true)
        {
            $remaining = $TimeoutSeconds - $timer.Elapsed.TotalSeconds
            if ($remaining -le 0)
            {
                $errorMessage = $script:localizedData.AgentReadinessTimeout -f $ServerConnection.ServerInstance, $TimeoutSeconds, $lastObservation
                throw [System.TimeoutException]::new($errorMessage)
            }

            # SQL timeouts use whole seconds; this is a polling deadline, not cancellation.
            $ServerConnection.StatementTimeout = [System.Int32] [System.Math]::Ceiling([System.Math]::Min(5, $remaining))
            try
            {
                $result = $ServerConnection.ExecuteWithResults($query, $false)
            }
            catch
            {
                $errorMessage = $script:localizedData.FailedInFunction -f 'Wait-SqlReplicationAgent'
                New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
            }

            if ($null -eq $result -or $result.Tables.Count -ne 1 -or $result.Tables[0].Rows.Count -ne 1)
            {
                New-InvalidOperationException -Message ($script:localizedData.AgentStateInvalid -f $ServerConnection.ServerInstance)
            }

            $state = $result.Tables[0].Rows[0]
            if ($state.ServiceStatus -isnot [System.Int32] -or $state.ServiceStatus -notin @(1, 2, 3, 4, 5, 6, 7) -or
                $state.AgentXpsEnabled -isnot [System.Int32] -or $state.AgentXpsEnabled -notin @(0, 1))
            {
                New-InvalidOperationException -Message ($script:localizedData.AgentStateInvalid -f $ServerConnection.ServerInstance)
            }

            $canInspectStartup = $state.ServiceStatus -eq 4 -and $state.AgentXpsEnabled -eq 1
            $validStartupFlag = $state.IsStarting -is [System.Int32] -and $state.IsStarting -in @(0, 1)
            if (-not $validStartupFlag -and ($canInspectStartup -or $state.IsStarting -isnot [System.DBNull]))
            {
                New-InvalidOperationException -Message ($script:localizedData.AgentStateInvalid -f $ServerConnection.ServerInstance)
            }

            # Only a running Agent with available XPs can supply its startup flag.
            if ($canInspectStartup -and $state.IsStarting -eq 0)
            {
                return
            }

            if ($canInspectStartup)
            {
                $lastObservation = $script:localizedData.AgentStateObservation -f $state.ServiceStatus, $state.IsStarting
            }
            else
            {
                $lastObservation = $script:localizedData.Agent_Inspection_Pending -f $state.ServiceStatus, $state.AgentXpsEnabled
            }
            Write-Verbose -Message $lastObservation
            $remaining = [System.Math]::Max(0, $TimeoutSeconds - $timer.Elapsed.TotalSeconds)
            $delay = [System.Int32] [System.Math]::Floor([System.Math]::Min($PollIntervalSeconds, $remaining) * 1000)
            if ($delay -gt 0)
            {
                Start-Sleep -Milliseconds $delay
            }
        }
    }
    finally
    {
        $ServerConnection.StatementTimeout = $originalTimeout
    }
}
