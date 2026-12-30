<#
    .SYNOPSIS
        Uses a file system path under the supplied share credentials.

    .DESCRIPTION
        Resolves a PowerShell path and keeps the optional UNC connection open
        while the caller works with the native file system path.

    .PARAMETER Path
        Specifies a native file system path or a path on a FileSystem drive.

    .PARAMETER SourceCredential
        Specifies the account that can access a UNC path.

    .PARAMETER Operation
        Specifies the script block that receives the resolved native path.

    .PARAMETER Force
        Suppress the share connection prompt unless the caller requests confirmation.

    .EXAMPLE
        Use-SqlServerUpdateFilePath -Path '\\FileServer\SQL\Update.exe' -Operation { param ($path) Get-Item -LiteralPath $path }

    .INPUTS
        None.

    .OUTPUTS
        `System.Object`

        Returns the output of the supplied file operation.
#>
function Use-SqlServerUpdateFilePath
{
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Low')]
    [OutputType([System.Object])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter()]
        [System.Management.Automation.PSCredential]
        $SourceCredential,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ScriptBlock]
        $Operation,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    $providerInfo = $null
    $driveInfo = $null
    $driveParameters = $null
    $driveCreated = $false
    $operationError = $null

    if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
    {
        $ConfirmPreference = 'None'
    }

    try
    {
        $nativePath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath(
            $Path, [ref] $providerInfo, [ref] $driveInfo
        )
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    if ($providerInfo.Name -ne 'FileSystem')
    {
        $exception = New-Exception -Message ($script:localizedData.Use_SqlServerUpdateFilePath_InvalidProvider -f $Path)
        $operationError = New-ErrorRecord -Exception $exception -ErrorId 'USSUFP0001' -ErrorCategory 'InvalidArgument' -TargetObject $Path
        $PSCmdlet.ThrowTerminatingError($operationError)
    }

    if ($SourceCredential -and $nativePath -match '^(\\\\[^\\]+\\[^\\]+)(?:\\|$)')
    {
        $shareRoot = $Matches[1]
        $description = $script:localizedData.Use_SqlServerUpdateFilePath_ConnectDescription -f $shareRoot
        $confirmation = $script:localizedData.Use_SqlServerUpdateFilePath_ConnectConfirmation -f $shareRoot
        $caption = $script:localizedData.Use_SqlServerUpdateFilePath_ConnectCaption

        if (-not $PSCmdlet.ShouldProcess($description, $confirmation, $caption))
        {
            return
        }

        $driveName = [System.Guid]::NewGuid().ToString('N')

        $driveParameters = @{
            Name = $driveName
            PSProvider = 'FileSystem'
            Root = $shareRoot
            Credential = $SourceCredential
            ErrorAction = 'Stop'
        }
    }

    try
    {
        if ($driveParameters)
        {
            $null = New-PSDrive @driveParameters
            $driveCreated = $true
        }

        $operationResult = & $Operation $nativePath
    }
    catch
    {
        $operationError = $_
    }
    finally
    {
        if ($driveCreated)
        {
            try
            {
                Remove-PSDrive -Name $driveName -Force -ErrorAction 'Stop'
            }
            catch
            {
                if ($null -eq $operationError)
                {
                    $operationError = $_
                }
                else
                {
                    $message = $script:localizedData.Use_SqlServerUpdateFilePath_CleanupFailed -f $operationError, $_
                    $recommendedAction = if ($null -ne $operationError.ErrorDetails)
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
        $PSCmdlet.ThrowTerminatingError($operationError)
    }

    return $operationResult
}
