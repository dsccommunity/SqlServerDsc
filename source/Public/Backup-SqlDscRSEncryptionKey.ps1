<#
    .SYNOPSIS
        Backs up the encryption key for SQL Server Reporting Services.

    .DESCRIPTION
        Backs up the encryption key for SQL Server Reporting Services or
        Power BI Report Server by calling the `BackupEncryptionKey` method
        on the `MSReportServer_ConfigurationSetting` CIM instance.

        The encryption key is essential for decrypting stored credentials
        and connection strings in the report server database. This backup
        should be stored securely and is required for disaster recovery
        or migration scenarios.

        The configuration CIM instance can be obtained using the
        `Get-SqlDscRSConfiguration` command and passed via the pipeline.

    .PARAMETER Configuration
        Specifies the `MSReportServer_ConfigurationSetting` CIM instance for
        the Reporting Services instance. This can be obtained using the
        `Get-SqlDscRSConfiguration` command. This parameter accepts pipeline
        input.

    .PARAMETER Path
        Specifies the full path where the encryption key backup file will
        be saved. The file extension should be .snk (Strong Name Key).

    .PARAMETER Password
        Specifies the password to protect the encryption key backup file.
        This password will be required when restoring the encryption key.

    .PARAMETER Credential
        Specifies the credentials to use when accessing a UNC path. Use this
        parameter when the Path is a network share that requires authentication.

    .PARAMETER DriveName
        Specifies the name of the temporary PSDrive to create when accessing
        a UNC path with credentials. Defaults to 'RSKeyBackup'. This parameter
        can only be used together with the Credential parameter.

    .PARAMETER PassThru
        If specified, returns the configuration CIM instance after backing
        up the encryption key.

    .PARAMETER Force
        If specified, suppresses the confirmation prompt.

    .EXAMPLE
        $password = Read-Host -AsSecureString -Prompt 'Enter backup password'
        Get-SqlDscRSConfiguration -InstanceName 'SSRS' | Backup-SqlDscRSEncryptionKey -Path 'C:\Backup\RSKey.snk' -Password $password

        Backs up the encryption key to a local file.

    .EXAMPLE
        $password = ConvertTo-SecureString -String 'MyP@ssw0rd' -AsPlainText -Force
        $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
        Backup-SqlDscRSEncryptionKey -Configuration $config -Path '\\Server\Share\RSKey.snk' -Password $password -Credential (Get-Credential) -Force

        Backs up the encryption key to a UNC path with credentials and
        without confirmation.

    .EXAMPLE
        $password = Read-Host -AsSecureString -Prompt 'Enter backup password'
        Get-SqlDscRSConfiguration -InstanceName 'SSRS' | Backup-SqlDscRSEncryptionKey -Path 'C:\Backup\RSKey.snk' -Password $password -PassThru

        Backs up the encryption key and returns the configuration CIM instance.

    .INPUTS
        `Microsoft.Management.Infrastructure.CimInstance`

        Accepts MSReportServer_ConfigurationSetting CIM instance via pipeline.

    .OUTPUTS
        None. By default, this command does not generate any output.

    .OUTPUTS
        `Microsoft.Management.Infrastructure.CimInstance`

        When PassThru is specified, returns the MSReportServer_ConfigurationSetting
        CIM instance.

    .NOTES
        Store the backup file and password securely. They are required to
        restore the encryption key in disaster recovery scenarios or when
        migrating to a new server.

    .LINK
        https://docs.microsoft.com/en-us/sql/reporting-services/wmi-provider-library-reference/configurationsetting-method-backupencryptionkey
#>
function Backup-SqlDscRSEncryptionKey
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the examples use pipeline input the rule cannot validate.')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Low')]
    [OutputType([Microsoft.Management.Infrastructure.CimInstance])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [System.Object]
        $Configuration,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.Security.SecureString]
        $Password,

        [Parameter(ParameterSetName = 'ByCredential')]
        [System.Management.Automation.PSCredential]
        $Credential,

        [Parameter(ParameterSetName = 'ByCredential')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $DriveName = 'RSKeyBackup',

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $PassThru,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    process
    {
        if ($Force.IsPresent -and -not $Confirm)
        {
            $ConfirmPreference = 'None'
        }

        $instanceName = $Configuration.InstanceName

        Write-Verbose -Message ($script:localizedData.Backup_SqlDscRSEncryptionKey_BackingUp -f $instanceName, $Path)

        $descriptionMessage = $script:localizedData.Backup_SqlDscRSEncryptionKey_ShouldProcessDescription -f $instanceName, $Path
        $confirmationMessage = $script:localizedData.Backup_SqlDscRSEncryptionKey_ShouldProcessConfirmation -f $instanceName
        $captionMessage = $script:localizedData.Backup_SqlDscRSEncryptionKey_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            $passwordBstr = [System.IntPtr]::Zero
            $errorMessage = $script:localizedData.Backup_SqlDscRSEncryptionKey_FailedToBackup -f $instanceName
            $errorParameters = @{
                ErrorId       = 'BSRSEK0001'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = $Configuration
            }

            try
            {
                $passwordBstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($Password)
                $invokeRsCimMethodParameters = @{
                    CimInstance = $Configuration
                    MethodName  = 'BackupEncryptionKey'
                    Arguments   = @{
                        Password = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordBstr)
                    }
                }

                $result = Invoke-RsCimMethod @invokeRsCimMethodParameters -ErrorAction 'Stop'
                $keyData = $result.KeyFile
            }
            catch
            {
                $exception = New-Exception -Message $errorMessage -ErrorRecord $_
                $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters -Exception $exception))
            }
            finally
            {
                $invokeRsCimMethodParameters = $null

                if ($passwordBstr -ne [System.IntPtr]::Zero)
                {
                    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordBstr)
                }
            }

            $psDriveCreated = $false
            $operationError = $null

            try
            {
                if ($PSBoundParameters.ContainsKey('Credential'))
                {
                    $parentPath = Split-Path -Path $Path -Parent -ErrorAction 'Stop'

                    if ($parentPath -match '^\\\\')
                    {
                        # The temporary drive authenticates the connection to the UNC path.
                        $driveParameters = @{
                            Name       = $DriveName
                            PSProvider = 'FileSystem'
                            Root       = $parentPath
                            Credential = $Credential
                        }

                        $null = New-PSDrive @driveParameters -ErrorAction 'Stop'
                        $psDriveCreated = $true
                    }
                }

                [System.IO.File]::WriteAllBytes($Path, $keyData)
            }
            catch
            {
                $operationError = $_
            }
            finally
            {
                if ($psDriveCreated)
                {
                    try
                    {
                        Remove-PSDrive -Name $DriveName -Force -ErrorAction 'Stop'
                    }
                    catch
                    {
                        if ($null -eq $operationError)
                        {
                            $operationError = $_
                        }
                        else
                        {
                            $errorMessage = $script:localizedData.Remove_RSEncryptionKeyTemporaryDrive_Failed -f
                                $errorMessage, $operationError, $DriveName, $_
                        }
                    }
                }
            }

            if ($null -ne $operationError)
            {
                # All items in the pipeline share this path and temporary drive.
                $exception = New-Exception -Message $errorMessage -ErrorRecord $operationError
                $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters -Exception $exception))
            }
        }

        if ($PassThru.IsPresent)
        {
            return $Configuration
        }
    }
}
