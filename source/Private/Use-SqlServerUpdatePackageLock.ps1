<#
    .SYNOPSIS
        Reserves a package path for one change.

    .DESCRIPTION
        Creates an exclusive lock file beside the package. Runs the operation
        only if the lock is available. Closes the lock after the operation.

    .PARAMETER FilePath
        Specifies the native path of the package on disk or on a share.

    .PARAMETER Operation
        Specifies the operation that changes the package.

    .PARAMETER Force
        Suppresses confirmation unless the caller specifies Confirm.

    .EXAMPLE
        Use-SqlServerUpdatePackageLock -FilePath $destination -Operation { [System.IO.File]::Move($stagedFile, $destination) }

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Use-SqlServerUpdatePackageLock
{
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Low')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $FilePath,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ScriptBlock]
        $Operation,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
    {
        $ConfirmPreference = 'None'
    }

    $description = $script:localizedData.Use_SqlServerUpdatePackageLock_Description -f $FilePath
    $confirmation = $script:localizedData.Use_SqlServerUpdatePackageLock_Confirmation -f $FilePath
    $caption = $script:localizedData.Use_SqlServerUpdatePackageLock_Caption
    if (-not $PSCmdlet.ShouldProcess($description, $confirmation, $caption))
    {
        return
    }

    # CreateNew never takes ownership of an existing file. The file server
    # arbitrates competing requests, including those from different hosts.
    $lockPath = "$FilePath.lock"
    try
    {
        # On .NET Framework, 'Write' can also bind to the FileSystemRights overload.
        $packageLock = [System.IO.FileStream]::new(
            $lockPath,
            [System.IO.FileMode]::CreateNew,
            [System.IO.FileAccess]::Write,
            [System.IO.FileShare]::None,
            4096,
            [System.IO.FileOptions]::DeleteOnClose
        )
    }
    catch
    {
        $message = $script:localizedData.Use_SqlServerUpdatePackageLock_CreateFailed -f $lockPath, $_
        $exception = New-Exception -Message $message -ErrorRecord $_
        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'USSUPL0001' -ErrorCategory 'OpenError' -TargetObject $lockPath
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    $operationError = $null
    try
    {
        $null = & $Operation
    }
    catch
    {
        $operationError = $_
    }
    finally
    {
        try
        {
            $packageLock.Dispose()
        }
        catch
        {
            if ($null -eq $operationError)
            {
                $operationError = $_
            }
            else
            {
                $message = $script:localizedData.Use_SqlServerUpdatePackageLock_CleanupFailed -f $operationError, $_
                $recommendedAction = if ($null -ne $operationError.ErrorDetails)
                {
                    $operationError.ErrorDetails.RecommendedAction
                }

                $operationError.ErrorDetails = [System.Management.Automation.ErrorDetails]::new($message)
                $operationError.ErrorDetails.RecommendedAction = $recommendedAction
            }
        }
    }

    if ($null -ne $operationError)
    {
        $PSCmdlet.ThrowTerminatingError($operationError)
    }
}
