<#
    .SYNOPSIS
        Ensure the correct module stubs are loaded.

    .PARAMETER SQLVersion
        The major version of the SQL instance.

    .PARAMETER ModuleName
        The name of the module to load the stubs for. Default is 'SqlServer'.

    .OUTPUTS
        [System.String]

        The name of the module that was imported if the parameter PassThru was specified.
#>
function Import-SqlModuleStub
{
    [CmdletBinding(DefaultParameterSetName = 'Module')]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true, ParameterSetName = 'Version')]
        [System.UInt32]
        $SQLVersion,

        [Parameter(ParameterSetName = 'Module')]
        [ValidateSet('SQLPS', 'SqlServer')]
        [System.String]
        $ModuleName = 'SqlServer',

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $PassThru
    )

    <#
        Translate the module names to their appropriate stub name.
        This must be the correct casing to work cross-platform.
    #>
    $modulesAndStubs = @{
        SQLPS     = 'SQLPSStub'
        SqlServer = 'SqlServerStub'
    }

    # Determine which module to ensure is loaded based on the parameters passed
    if ( $PsCmdlet.ParameterSetName -eq 'Version' )
    {
        if ( $SQLVersion -le 12 )
        {
            $ModuleName = 'SQLPS'
        }
        elseif ( $SQLVersion -ge 13 )
        {
            $ModuleName = 'SqlServer'
        }
    }

    # Get the stub name
    $stubModuleName = $modulesAndStubs.$ModuleName

    # Ensure none of the other stub modules are loaded
    [System.Array] $otherStubModules = $modulesAndStubs.Values | Where-Object -FilterScript {
        $_ -ne $stubModuleName
    }

    Get-Module -Name $otherStubModules -All | Remove-Module -Force

    # If the desired module is not loaded, load it now
    if ( -not ( Get-Module -Name $stubModuleName ) )
    {
        # Build the path to the module stub
        $moduleStubPath = Join-Path -Path ( Join-Path -Path ( Join-Path -Path ( Split-Path -Path $PSScriptRoot -Parent ) -ChildPath Unit ) -ChildPath Stubs ) -ChildPath "$($stubModuleName).psm1"

        Import-Module -Name $moduleStubPath -Force -Global -WarningAction 'SilentlyContinue'
    }

    if ($PassThru.IsPresent)
    {
        return $stubModuleName
    }
}

<#
    .SYNOPSIS
        Ensure the module stubs are unloaded.
#>
function Remove-SqlModuleStub
{
    [CmdletBinding()]
    param
    (
        [Parameter()]
        [ValidateSet('SQLPSStub', 'SqlServerStub')]
        [System.String[]]
        $Name = @(
            # Possible stub modules.
            'SQLPSStub'
            'SqlServerStub'
        )
    )

    Get-Module $Name -All | Remove-Module -Force
}

<#
    .SYNOPSIS
        Installs the PowerShell module 'LoopbackAdapter' from PowerShell Gallery
        and creates a new network loopback adapter.

    .PARAMETER AdapterName
        The name of the loopback adapter to create.
#>
function New-IntegrationLoopbackAdapter
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $AdapterName
    )

    $loopbackAdapterModuleName = 'LoopbackAdapter'

    # Ensure the loopback adapter module is downloaded
    if (-not (Get-Module -Name $loopbackAdapterModuleName -ListAvailable))
    {
        throw ('Missing module ''{0}''' -f $loopbackAdapterModuleName)
    }

    # Import the loopback adapter module
    Import-Module -Name $loopbackAdapterModuleName -Force

    $loopbackAdapterParameters = @{
        Name = $AdapterName
    }

    try
    {
        # Does the loopback adapter already exist?
        $null = Get-LoopbackAdapter @loopbackAdapterParameters
    }
    catch
    {
        # The loopback Adapter does not exist so create it
        $loopbackAdapterParameters['Force'] = $true
        $loopbackAdapterParameters['ErrorAction'] = 'Stop'

        $null = New-LoopbackAdapter @loopbackAdapterParameters
    } # try
} # function New-IntegrationLoopbackAdapter

<#
    .SYNOPSIS
        Removes a new network loopback adapter.

    .PARAMETER AdapterName
        The name of the loopback adapter to remove.
#>
function Remove-IntegrationLoopbackAdapter
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [String]
        $AdapterName
    )

    $loopbackAdapterParameters = @{
        Name = $AdapterName
    }

    try
    {
        # Does the loopback adapter exist?
        $null = Get-LoopbackAdapter @loopbackAdapterParameters
    }
    catch
    {
        # Loopback Adapter does not exist - do nothing
        return
    }

    if ($env:APPVEYOR)
    {
        # Running in AppVeyor so force silent uninstall of LoopbackAdapter
        $forceUninstall = $true
    }
    else
    {
        $forceUninstall = $false
    }

    $loopbackAdapterParameters['Force'] = $forceUninstall

    # Remove Loopback Adapter
    Remove-LoopbackAdapter @loopbackAdapterParameters
} # function Remove-IntegrationLoopbackAdapter

<#
    .SYNOPSIS
        Returns the IP network address from an IPv4 address and prefix length.

    .PARAMETER IpAddress
        The IP address to look up.

    .PARAMETER PrefixLength
        The prefix length of the network.
#>
function Get-NetIPAddressNetwork
{
    param
    (
        [Parameter(Mandatory = $true)]
        [IPAddress]
        $IPAddress,

        [Parameter(Mandatory = $true)]
        [System.UInt32]
        $PrefixLength
    )

    $cidrNotation = $PrefixLength

    # Create array to hold our output mask.
    $subnetMaskOctet = @()

    # For loop to run through each octet.
    for ($octetNumber = 0; $octetNumber -lt 4; $octetNumber++)
    {
        # If there are 8 or more bits left.
        if ($cidrNotation -gt 7)
        {
            # Add 255 to mask array, and subtract 8 bits.
            $subnetMaskOctet += [byte] 255
            $cidrNotation -= 8
        }
        else
        {
            <#
                Bits are less than 8, calculate octet bits and
                zero out the $cidrNotation variable.
            #>
            $subnetMaskOctet += [byte] 255 -shl (8 - $cidrNotation)
            $cidrNotation = 0
        }
    }

    # Convert the calculated octets to the subnet representation.
    $subnetMask = [IPAddress] ($subnetMaskOctet -join '.')

    $networkAddress = ([IPAddress]($IPAddress.Address -band $subnetMask.Address)).IPAddressToString

    $networkObject = [PSCustomObject] @{
        IPAddress      = $IPAddress
        PrefixLength   = $PrefixLength
        SubnetMask     = $subnetMask
        NetworkAddress = $networkAddress
    }

    return $networkObject
}

<#
    .SYNOPSIS
        This command will create a new self-signed certificate to be used to
        secure Sql Server connection.

    .OUTPUTS
        Returns the created certificate. Writes the path to the public
        certificate in the machine environment variable $env:sqlPrivateCertificatePath,
        and the certificate thumbprint in the machine environment variable
        $env:SqlCertificateThumbprint.
#>
function New-SQLSelfSignedCertificate
{
    [CmdletBinding()]
    param ()

    $sqlPublicCertificatePath = Join-Path -Path $env:temp -ChildPath 'SqlPublicKey.cer'
    $sqlPrivateCertificatePath = Join-Path -Path $env:temp -ChildPath 'SqlPrivateKey.cer'
    $sqlPrivateKeyPassword = ConvertTo-SecureString -String "1234" -Force -AsPlainText

    $certificateSubject = $env:COMPUTERNAME

    <#
        There are build workers still on Windows Server 2012 R2 so let's
        use the alternate method of New-SelfSignedCertificate.
    #>
    Import-Module -Name 'PSPKI'

    $newSelfSignedCertificateExParameters = @{
        Subject            = "CN=$certificateSubject"
        EKU                = 'Server Authentication'
        KeyUsage           = 'KeyEncipherment, DataEncipherment'
        <#
            Include 'localhost' so that connections to 'localhost\<instance>' pass
            the server certificate name validation, which is enforced by default
            by SQL Server 2025 (Microsoft.Data.SqlClient) when encryption is used.
        #>
        SAN                = @("dns:$certificateSubject", 'dns:localhost')
        FriendlyName       = 'Sql Encryption certificate'
        Path               = $sqlPrivateCertificatePath
        Password           = $sqlPrivateKeyPassword
        Exportable         = $true
        KeyLength          = 2048
        ProviderName       = 'Microsoft Enhanced Cryptographic Provider v1.0'
        AlgorithmName      = 'RSA'
        SignatureAlgorithm = 'SHA256'
    }

    $certificate = New-SelfSignedCertificateEx @newSelfSignedCertificateExParameters

    Write-Verbose -Message ('Created self-signed certificate ''{0}'' with thumbprint ''{1}''.' -f $certificate.Subject, $certificate.Thumbprint)

    # Update a machine and session environment variable with the path to the private certificate.
    [Environment]::SetEnvironmentVariable('SqlPrivateCertificatePath', $sqlPrivateCertificatePath, 'Machine')
    Write-Verbose -Message ('Machine environment variable SqlPrivateCertificatePath set to ''{0}''' -f [System.Environment]::GetEnvironmentVariable('SqlPrivateCertificatePath', 'Machine'))

    $env:SqlPrivateCertificatePath = $sqlPrivateCertificatePath
    Write-Verbose -Message ('Session environment variable $env:SqlPrivateCertificatePath set to ''{0}''' -f $env:SqlPrivateCertificatePath)

    # Update a machine and session environment variable with the thumbprint of the certificate.
    [Environment]::SetEnvironmentVariable('SqlCertificateThumbprint', $certificate.Thumbprint, 'Machine')
    Write-Verbose -Message ('Machine environment variable $env:SqlCertificateThumbprint set to ''{0}''' -f [System.Environment]::GetEnvironmentVariable('SqlCertificateThumbprint', 'Machine'))

    $env:SqlCertificateThumbprint = $certificate.Thumbprint
    Write-Verbose -Message ('Session environment variable $env:SqlCertificateThumbprint set to ''{0}''' -f $env:SqlCertificateThumbprint)

    # Import the created certificate into the Local Machine Trusted Root store
    try
    {
        Import-PfxCertificate -FilePath $sqlPrivateCertificatePath -Password $sqlPrivateKeyPassword -CertStoreLocation 'Cert:\LocalMachine\Root' -ErrorAction Stop | Out-Null
        Write-Verbose -Message ('Imported certificate into Cert:\\LocalMachine\\Root with thumbprint ''{0}''.' -f $certificate.Thumbprint)
    }
    catch
    {
        Write-Warning -Message ('Failed to import certificate into trusted root store: {0}' -f $_.Exception.Message)
    }

    return $certificate
}

<#
    .SYNOPSIS
        Returns $true if the environment variable CONFIGURATION is set to the value
        passed in the parameter Category.

    .PARAMETER Category
        One or more categories to check if they are set in $env:TEST_CONFIGURATION.
#>
function Test-ContinuousIntegrationTaskCategory
{
    [OutputType([System.Boolean])]
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String[]]
        $Category
    )

    $result = $false

    if ($env:TEST_CONFIGURATION -in $Category)
    {
        $result = $true
    }

    return $result
}

<#
    .SYNOPSIS
        Used to test arguments passed to Start-SqlSetupProcess while inside and It-block.

        This function must be called inside a Mock, since it depends being run inside an It-block.

    .PARAMETER Argument
        A string containing all the arguments separated with space and each argument should start with '/'.
        Only the first string in the array is evaluated.

    .PARAMETER ExpectedArgument
        A hash table containing all the expected arguments.
#>
function Test-SetupArgument
{
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Argument,

        [Parameter(Mandatory = $true)]
        [System.Collections.Hashtable]
        $ExpectedArgument
    )

    $argumentHashTable = @{}

    # Break the argument string into a hash table
    ($Argument -split ' ?/') | ForEach-Object -Process {
        <#
            This regex must support different types of values, and no values:
            /ENU /ACTION="Install" /FEATURES=SQLENGINE /SQLSYSADMINACCOUNTS="COMPANY\sqladmin" "COMPANY\SQLAdmins" /FailoverClusterDisks="Backup; SysData; TempDbData; TempDbLogs; UserData; UserLogs"
        #>
        if ($_ -imatch '(\w+)(=([^\/]+)"?)?')
        {
            $key = $Matches[1]
            if ($key -in @('FailoverClusterDisks', 'FailoverClusterIPAddresses'))
            {
                $value = ($Matches[3] -replace '" "', '; ') -replace '"', ''
            }
            elseif ($key -in @('SkipRules'))
            {
                # Do no transformation.
                $value = $Matches[3]
            }
            else
            {
                $value = ($Matches[3] -replace '" "', ' ') -replace '"', ''
            }

            $argumentHashTable.Add($key, $value)
        }
    }

    $actualValues = $argumentHashTable.Clone()

    # Limit the output in the console when everything is fine.
    if ($actualValues.Count -ne $ExpectedArgument.Count)
    {
        Write-Warning -Message 'Verified the setup argument count (expected vs actual)'
        Write-Warning -Message ('Expected: {0}' -f ($ExpectedArgument.Keys -join ','))
        Write-Warning -Message ('Actual: {0}' -f ($actualValues.Keys -join ','))
    }

    # Start by checking whether we have the same number of parameters
    $actualValues.Count | Should -Be $ExpectedArgument.Count `
        -Because ('the expected arguments was: {0}' -f ($ExpectedArgument.Keys -join ','))

    Write-Verbose -Message 'Verified actual setup argument values against expected setup argument values'

    foreach ($argumentKey in $ExpectedArgument.Keys)
    {
        $argumentKeyName = $actualValues.GetEnumerator() |
            Where-Object -FilterScript {
                $_.Name -eq $argumentKey
            } | Select-Object -ExpandProperty 'Name'

        $argumentKeyName | Should -Be $argumentKey -Because 'the argument should have been included when setup.exe was called'

        $argumentValue = $actualValues.$argumentKey
        $argumentValue | Should -Be $ExpectedArgument.$argumentKey -Because 'the argument should have been set to the correct value when calling setup.exe'
    }
}

<#
    .SYNOPSIS
        Installs the requested SqlServer module version for CI.

    .DESCRIPTION
        Installs the requested version from PSGallery if it is missing.
        Verifies that PowerShell can find that version after installation.

    .PARAMETER Version
        Specifies the exact version of SqlServer to install.

    .EXAMPLE
        Install-SqlServerModuleForCI -Version '22.4.5.1' -ErrorAction 'Stop'

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Install-SqlServerModuleForCI
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version
    )

    $moduleSpecification = @{
        ModuleName      = 'SqlServer'
        RequiredVersion = $Version
    }

    if (Get-Module -FullyQualifiedName $moduleSpecification -ListAvailable)
    {
        return
    }

    $installParameters = @{
        Name            = 'SqlServer'
        Version         = $Version
        Scope           = 'AllUsers'
        Repository      = 'PSGallery'
        TrustRepository = $true
        Confirm         = $false
        ErrorAction     = 'Stop'
    }

    Install-PSResource @installParameters

    if (-not (Get-Module -FullyQualifiedName $moduleSpecification -ListAvailable))
    {
        throw "SqlServer $Version is unavailable after installation."
    }
}

<#
    .SYNOPSIS
        Remove installed module.

    .PARAMETER Name
        Specifies an array of module names to remove. Defaults to 'SqlServer' and
        'SQLPS'.

    .NOTES
        Removes any existing versions of the SqlServer and SQLPS module.
        Importing module SqlServerDsc will import the module SqlServer or SQLPS.
        If SqlServer is imported it will render it locked and it is not possible
        to switch to another version. Also, regardless of SqlServer or SQLPS it
        could load the wrong assembly versions which will break SqlServerDsc if,
        for example, SqlServer is switch to another version.
#>
function Remove-PowerShellModuleFromCI
{
    param
    (
        [Parameter()]
        [System.String[]]
        $Name = @('SqlServer', 'SQLPS')
    )

    Write-Information -MessageData 'Checking if any path in $env:PSModulePath contain a module that are not suppose to be present.' -InformationAction 'Continue'

    $sqlServerModule = Get-Module -Name $Name -ListAvailable

    if ($sqlServerModule)
    {
        $existingModulesString = $sqlServerModule |
            Select-Object -Property @(
                'Name',
                'Version',
                @{
                    Name = 'Prerelease'
                    Expression = { $_.PrivateData.PSData.Prerelease }
                },
                'Path'
            ) |
            Out-String

        Write-Information -MessageData ('Existing modules: {0}' -f $existingModulesString) -InformationAction 'Continue'

        Write-Information -MessageData 'Removing the found modules.' -InformationAction 'Continue'

        # Remove versions, removes each file to detect if any file cannot be removed (e.g. locked assembly).
        $sqlServerModule |
            ForEach-Object -Process {
                Write-Information -MessageData ('Removing module version: {0}' -f $_.ModuleBase) -InformationAction 'Continue'

                $_.ModuleBase |
                    Remove-Item -Recurse -Force -ErrorAction 'Stop'
            }

        # Remove the module folder that is left by previous call.
        $sqlServerModule |
            ForEach-Object -Process {
                $parentFolder = Split-Path -Path $_.ModuleBase

                # Only remove if the path exist and does not end with '/Modules'.
                if ($parentFolder -notmatch 'modules$' -and (Test-Path -Path $parentFolder))
                {
                    Write-Information -MessageData ('Removing module folder: {0}' -f $parentFolder) -InformationAction 'Continue'

                    $parentFolder |
                        Remove-Item -Recurse -Force -ErrorAction 'Stop'
                }
            }
    }
    else
    {
        Write-Information -MessageData 'No existing SqlServer or SQLPS modules, nothing to remove.' -InformationAction 'Continue'
    }
}

$script:mediaDiscoveryErrors = @{}

<#
    .SYNOPSIS
        Opens a response for an integration media download.

    .DESCRIPTION
        Creates a streaming web response with bounded connection and read timeouts.
        The caller must dispose the returned response after reading its stream.

    .PARAMETER Uri
        The Microsoft ISO or installer download URI.

    .EXAMPLE
        $response = Open-SqlIntegrationMediaResponse -Uri $mediaUri

    .INPUTS
        None.

    .OUTPUTS
        System.Net.WebResponse
        The transport response that owns the download stream.
#>
function Open-SqlIntegrationMediaResponse
{
    [CmdletBinding()]
    [OutputType([System.Net.WebResponse])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Uri]
        $Uri
    )

    $request = [System.Net.WebRequest]::Create($Uri)
    $request.Timeout = 300000
    $request.ReadWriteTimeout = 300000
    return $request.GetResponse()
}

<#
    .SYNOPSIS
        Acquires the media selected by an integration test configuration.

    .DESCRIPTION
        Runs during discovery before integration setup. Reuses completed files.
        Remembers terminal errors so later containers fail discovery without
        repeating the same exhausted download for every test file.

    .PARAMETER Configuration
        The pipeline TEST_CONFIGURATION category.

    .PARAMETER ReportingServices
        Acquires the Reporting Services installer instead of the SQL ISO.

    .EXAMPLE
        Initialize-SqlIntegrationMedia -Configuration $env:TEST_CONFIGURATION

    .EXAMPLE
        Initialize-SqlIntegrationMedia -Configuration $env:TEST_CONFIGURATION -ReportingServices

    .INPUTS
        None.

    .OUTPUTS
        System.IO.FileInfo
        The completed ISO or installer.
#>
function Initialize-SqlIntegrationMedia
{
    [CmdletBinding()]
    [OutputType([System.IO.FileInfo])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateSet('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019',
            'Integration_SQL2022', 'Integration_SQL2025', 'Integration_SQL2017_RS',
            'Integration_SQL2019_RS', 'Integration_SQL2022_RS', 'Integration_PowerBI')]
        [System.String]
        $Configuration,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $ReportingServices
    )

    $mediaKind = if ($ReportingServices) { 'ReportingServices' } else { 'SqlIso' }
    $cacheKey = '{0}/{1}' -f $Configuration, $mediaKind
    if ($script:mediaDiscoveryErrors.ContainsKey($cacheKey))
    {
        throw $script:mediaDiscoveryErrors[$cacheKey]
    }

    $year = if ($Configuration -eq 'Integration_PowerBI') { '2022' } else { $Configuration -replace '^Integration_SQL|_RS$', '' }
    $sqlMediaUrls = @{
        '2016' = 'https://download.microsoft.com/download/9/0/7/907AD35F-9F9C-43A5-9789-52470555DB90/ENU/SQLServer2016SP1-FullSlipstream-x64-ENU.iso'
        '2017' = 'https://download.microsoft.com/download/E/F/2/EF23C21D-7860-4F05-88CE-39AA114B014B/SQLServer2017-x64-ENU.iso'
        '2019' = 'https://download.microsoft.com/download/7/c/1/7c14e92e-bdcb-4f89-b7cf-93543e7112d1/SQLServer2019-x64-ENU-Dev.iso'
        '2022' = 'https://download.microsoft.com/download/3/8/d/38de7036-2433-4207-8eae-06e247e17b25/SQLServer2022-x64-ENU-Dev.iso'
        '2025' = 'https://download.microsoft.com/download/dea8c210-c44a-4a9d-9d80-0c81578860c5/ENU/SQLServer2025-x64-ENU-EntDev.iso'
    }
    $reportingMediaUrls = @{
        '2017' = 'https://download.microsoft.com/download/e/6/4/e6477a2a-9b58-40f7-8ad6-62bb8491ea78/SQLServerReportingServices.exe'
        '2019' = 'https://download.microsoft.com/download/1/a/a/1aaa9177-3578-4931-b8f3-373b24f63342/SQLServerReportingServices.exe'
        '2022' = 'https://download.microsoft.com/download/8/3/2/832616ff-af64-42b5-a0b1-5eb07f71dec9/SQLServerReportingServices.exe'
        'PowerBI' = 'https://download.microsoft.com/download/2/7/3/2739a88a-4769-4700-8748-1a01ddf60974/PowerBIReportServer.exe'
    }

    try
    {
        if ($ReportingServices)
        {
            $key = if ($Configuration -eq 'Integration_PowerBI') { 'PowerBI' } else { $year }
            $uri = $reportingMediaUrls[$key]
            if (-not $uri)
            {
                throw ('No separate Reporting Services installer is configured for {0}.' -f $Configuration)
            }
            $fileName = if ($key -eq 'PowerBI') { 'PowerBIReportServer.exe' } else { 'SQLServerReportingServices.exe' }
        }
        else
        {
            $uri = $sqlMediaUrls[$year]
            $fileName = 'SQL{0}.iso' -f $year
        }

        $destination = Join-Path -Path $env:TEMP -ChildPath $fileName
        $resourceName = if ($ReportingServices) { 'SqlRSSetup' } else { 'SqlSetup' }
        $configurationPath = Join-Path -Path $PSScriptRoot -ChildPath "../Integration/Resources/DSC_$resourceName.config.json"
        if (Test-Path -LiteralPath $configurationPath -PathType Leaf)
        {
            $previousErrorActionPreference = $ErrorActionPreference
            $ErrorActionPreference = 'Stop'
            $configurationJson = Get-Content -LiteralPath $configurationPath -Raw -ErrorAction 'Stop'
            $ErrorActionPreference = $previousErrorActionPreference
            $configurationData = $configurationJson | ConvertFrom-Json
            $pathProperty = if ($ReportingServices) { 'MediaPath' } else { 'ImagePath' }
            $configuredPaths = @($configurationData.AllNodes.$pathProperty | Select-Object -Unique)
            if ($configuredPaths.Count -ne 1 -or [System.String]::IsNullOrWhiteSpace($configuredPaths[0]))
            {
                throw ('Specify one {0} in {1}.' -f $pathProperty, $configurationPath)
            }
            $destination = $configuredPaths[0]
        }
        if (Test-Path -LiteralPath $destination -PathType Leaf)
        {
            $previousErrorActionPreference = $ErrorActionPreference
            $ErrorActionPreference = 'Stop'
            $existing = Get-Item -LiteralPath $destination -ErrorAction 'Stop'
            $ErrorActionPreference = $previousErrorActionPreference
            if ($existing.Length -gt 0)
            {
                return $existing
            }
        }

        return Save-SqlIntegrationMediaFile -Uri $uri -DestinationPath $destination
    }
    catch
    {
        $script:mediaDiscoveryErrors[$cacheKey] = $_
        throw
    }
}

<#
    .SYNOPSIS
        Downloads SQL Server and Reporting Services test media with bounded retries.

    .DESCRIPTION
        Retries recognized transient HTTP and transport failures. Publishes the
        destination only after a download completes, and removes partial files.

    .PARAMETER Uri
        The Microsoft ISO or installer download URI.

    .PARAMETER DestinationPath
        The full path of the downloaded media file.

    .EXAMPLE
        Save-SqlIntegrationMediaFile -Uri $mediaUri -DestinationPath $mediaPath

    .INPUTS
        None.

    .OUTPUTS
        System.IO.FileInfo
        The completed media file.
#>
function Save-SqlIntegrationMediaFile
{
    [CmdletBinding()]
    [OutputType([System.IO.FileInfo])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Uri]
        $Uri,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DestinationPath
    )

    $partialPath = '{0}.{1}.partial' -f $DestinationPath, [System.IO.Path]::GetRandomFileName()
    $previousProgressPreference = $ProgressPreference
    $previousSecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol

    try
    {
        $ProgressPreference = 'SilentlyContinue'
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12

        for ($attempt = 1; $attempt -le 3; $attempt++)
        {
            try
            {
                $response = Open-SqlIntegrationMediaResponse -Uri $Uri
                try
                {
                    $sourceStream = $response.GetResponseStream()
                    $targetStream = $null
                    try
                    {
                        $targetStream = [System.IO.File]::Open($partialPath, [System.IO.FileMode]::CreateNew)
                        $sourceStream.CopyTo($targetStream, 81920)
                        $receivedLength = $targetStream.Length
                    }
                    finally
                    {
                        if ($null -ne $targetStream) { $targetStream.Dispose() }
                        $sourceStream.Dispose()
                    }

                    if ($response.ContentLength -ge 0 -and $receivedLength -ne $response.ContentLength)
                    {
                        throw [System.Net.WebException]::new(
                            'Integration media download did not receive the expected number of bytes.',
                            [System.Net.WebExceptionStatus]::ReceiveFailure)
                    }

                    if ($receivedLength -eq 0)
                    {
                        throw [System.IO.InvalidDataException]::new('Integration media download was empty.')
                    }
                }
                finally
                {
                    $response.Dispose()
                }

                if ([System.IO.File]::Exists($DestinationPath))
                {
                    [System.IO.File]::Replace($partialPath, $DestinationPath,
                        [System.Management.Automation.Language.NullString]::Value)
                }
                else
                {
                    [System.IO.File]::Move($partialPath, $DestinationPath)
                }
                $previousErrorActionPreference = $ErrorActionPreference
                $ErrorActionPreference = 'Stop'
                $mediaFile = Get-Item -LiteralPath $DestinationPath -ErrorAction 'Stop'
                $ErrorActionPreference = $previousErrorActionPreference

                return $mediaFile
            }
            catch
            {
                $exception = $_.Exception
                $retryable = $false
                $retryAfter = $null

                while ($null -ne $exception)
                {
                    if ($exception.GetType().FullName -eq 'System.Net.Http.HttpIOException' -and
                        [string] $exception.HttpRequestError -eq 'ResponseEnded')
                    {
                        $retryable = $true
                    }

                    if (-not $retryable -and $exception -is [System.Net.WebException])
                    {
                        $retryable = $exception.Status -in @(
                            [System.Net.WebExceptionStatus]::ConnectionClosed
                            [System.Net.WebExceptionStatus]::ConnectFailure
                            [System.Net.WebExceptionStatus]::ReceiveFailure
                            [System.Net.WebExceptionStatus]::Timeout
                        )
                    }

                    if (-not $retryable -and $exception -is [System.Net.Sockets.SocketException])
                    {
                        $retryable = $exception.SocketErrorCode -in @(
                            [System.Net.Sockets.SocketError]::ConnectionReset
                            [System.Net.Sockets.SocketError]::ConnectionAborted
                            [System.Net.Sockets.SocketError]::NetworkReset
                            [System.Net.Sockets.SocketError]::TimedOut
                        )
                    }

                    if ($null -ne $exception.PSObject.Properties['Response'] -and $null -ne $exception.Response)
                    {
                        if (-not $retryable)
                        {
                            $retryable = [int] $exception.Response.StatusCode -in @(408, 429, 500, 502, 503, 504)
                        }
                        if ($null -ne $exception.Response.Headers)
                        {
                            $retryAfter = [string] $exception.Response.Headers['Retry-After']
                        }
                        if ($exception.Response -is [System.IDisposable])
                        {
                            $exception.Response.Dispose()
                        }
                    }

                    $exception = $exception.InnerException
                }

                if (-not $retryable -or $attempt -eq 3)
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }

                $delaySeconds = 5 * $attempt
                $serverDelay = 0
                $retryDate = [System.DateTimeOffset]::MinValue
                if ($retryAfter -match '^\s*[0-9]+\s*$')
                {
                    if (-not [int]::TryParse($retryAfter, [ref] $serverDelay) -or $serverDelay -gt 60)
                    {
                        throw
                    }
                    $delaySeconds = [System.Math]::Max($delaySeconds, $serverDelay)
                }
                elseif ([System.DateTimeOffset]::TryParse($retryAfter, [ref] $retryDate))
                {
                    $delaySeconds = [System.Math]::Max($delaySeconds,
                        [System.Math]::Ceiling(($retryDate - [System.DateTimeOffset]::UtcNow).TotalSeconds))
                }

                if ($delaySeconds -gt 60)
                {
                    throw
                }

                # Discard partial data before another full download.
                if (Test-Path -LiteralPath $partialPath)
                {
                    $previousErrorActionPreference = $ErrorActionPreference
                    $ErrorActionPreference = 'Stop'
                    Remove-Item -LiteralPath $partialPath -Force -ErrorAction 'Stop'
                    $ErrorActionPreference = $previousErrorActionPreference
                }

                Write-Warning -Message (
                    'Integration media download attempt {0}/3 failed transiently; retrying in {1} seconds.' -f
                    $attempt, $delaySeconds)
                Start-Sleep -Seconds $delaySeconds
            }
        }
    }
    finally
    {
        $ProgressPreference = $previousProgressPreference
        [System.Net.ServicePointManager]::SecurityProtocol = $previousSecurityProtocol

        if (Test-Path -LiteralPath $partialPath)
        {
            $previousErrorActionPreference = $ErrorActionPreference
            $ErrorActionPreference = 'Stop'
            Remove-Item -LiteralPath $partialPath -Force -ErrorAction 'Stop'
            $ErrorActionPreference = $previousErrorActionPreference
        }
    }
}
