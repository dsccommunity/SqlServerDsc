<#
    .SYNOPSIS
        Starts the SQL setup process.

    .DESCRIPTION
        Starts Setup and waits for its exit code. Use WaitForExit when the
        caller owns files that must remain available until Setup finishes.

    .PARAMETER FilePath
        String containing the path to setup.exe.

    .PARAMETER ArgumentList
        The arguments that should be passed to setup.exe.

    .PARAMETER Timeout
        The timeout in seconds to wait for the process to finish. A timeout
        ends the wait and leaves the process running.

    .PARAMETER WaitForExit
        Wait for Setup to finish without a timeout.

    .EXAMPLE
        Start-SqlSetupProcess -FilePath 'C:\Media\Setup.exe' -ArgumentList '/Help' -Timeout 60

        Wait up to one minute for Setup.

    .EXAMPLE
        Start-SqlSetupProcess -FilePath 'C:\Media\Setup.exe' -ArgumentList '/Help' -WaitForExit

        Wait for Setup to exit.

    .INPUTS
        None.

    .OUTPUTS
        `System.Int32`

        Returns the exit code of Setup.

    .NOTES
        With Timeout, the command waits only for the process it starts.
        If the timeout expires, the command throws a terminating error
        and leaves Setup running. It returns no exit code.
        On Windows, use WaitForExit to wait without a time limit for Setup
        and all its child processes to finish before you remove temporary
        files or retry the installation.

        Behavior on Windows                     | -Timeout | -WaitForExit
        --------------------------------------- | -------- | ------------
        Waits for the Setup process             | Yes      | Yes
        Waits for all child processes           | No       | Yes
        Limits how long the command waits       | Yes      | No
        Returns an exit code before Setup exits | No       | No
#>
function Start-SqlSetupProcess
{
    [CmdletBinding(DefaultParameterSetName = 'Timeout')]
    [OutputType([System.Int32])]
    param
    (
        [Parameter(Mandatory = $true, Position = 0)]
        [System.String]
        $FilePath,

        [Parameter(Position = 1)]
        [System.String]
        $ArgumentList,

        [Parameter(Mandatory = $true, Position = 2, ParameterSetName = 'Timeout')]
        [System.UInt32]
        $Timeout,

        [Parameter(Mandatory = $true, ParameterSetName = 'WaitForExit')]
        [System.Management.Automation.SwitchParameter]
        $WaitForExit
    )

    $startProcessParameters = @{
        FilePath     = $FilePath
        ArgumentList = $ArgumentList
    }

    if ($WaitForExit)
    {
        try
        {
            $sqlSetupProcess = Start-Process @startProcessParameters -Wait -PassThru -NoNewWindow -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        return $sqlSetupProcess.ExitCode
    }

    $sqlSetupProcess = Start-Process @startProcessParameters -PassThru -NoNewWindow -ErrorAction 'Stop'

    Write-Verbose -Message ($script:localizedData.StartSetupProcess -f $sqlSetupProcess.Id, $startProcessParameters.FilePath, $Timeout) -Verbose

    Wait-Process -InputObject $sqlSetupProcess -Timeout $Timeout -ErrorAction 'Stop'

    return $sqlSetupProcess.ExitCode
}

