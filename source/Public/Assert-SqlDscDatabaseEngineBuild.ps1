<#
    .SYNOPSIS
        Verify the exact build of a running SQL Server Database Engine instance.

    .DESCRIPTION
        Read the running build with Get-SqlDscDatabaseEngineBuild. Stop the
        pipeline if the instance is not running, the read fails or a supplied
        expectation does not match. A newer build also fails the exact check.

    .PARAMETER InstanceName
        Specify the local instance name. Use MSSQLSERVER for the default instance.

    .PARAMETER ExpectedVersion
        Specify the exact four-part Database Engine version.

    .PARAMETER ExpectedKB
        Specify the expected Knowledge Base number with or without the KB prefix.
        Omit this parameter to skip the KB check.

    .PARAMETER ExpectedServicingBranch
        Specify Rtm, Gdr or CumulativeUpdate. Omit this parameter to skip the
        servicing branch check.

    .EXAMPLE
        Assert-SqlDscDatabaseEngineBuild -InstanceName 'Sales' -ExpectedVersion '16.0.4135.4'

        Verify the running version after a maintenance window.

    .EXAMPLE
        Assert-SqlDscDatabaseEngineBuild -InstanceName 'Sales' -ExpectedVersion '16.0.4135.4' -ExpectedKB 'KB5038325'

        Check that the running build reports the approved update.

    .EXAMPLE
        Assert-SqlDscDatabaseEngineBuild -InstanceName 'Sales' -ExpectedVersion '16.0.1125.1' -ExpectedServicingBranch 'Gdr'

        Verify the build and the GDR servicing branch.

    .EXAMPLE
        Assert-SqlDscDatabaseEngineBuild -InstanceName 'Sales' -ExpectedVersion '16.0.4135.4' -ExpectedKB 'KB5038325' -ExpectedServicingBranch 'CumulativeUpdate'

        Verify the exact build, KB and servicing branch before you continue.

    .INPUTS
        `System.String`

        You can pipe local instance names to this command. The first failure stops the pipeline.

    .OUTPUTS
        None.
#>
function Assert-SqlDscDatabaseEngineBuild
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [ValidatePattern('^[\p{L}_][\p{L}\p{Nd}_$#@]{0,15}$')]
        [System.String]
        $InstanceName,

        [Parameter(Mandatory = $true)]
        [ValidateScript({ $_.Revision -ge 0 })]
        [System.Version]
        $ExpectedVersion,

        [Parameter()]
        [ValidatePattern('^(?:KB)?[0-9]{6,8}$')]
        [System.String]
        $ExpectedKB,

        [Parameter()]
        [ValidateSet('Rtm', 'Gdr', 'CumulativeUpdate')]
        [System.String]
        $ExpectedServicingBranch
    )

    process
    {
        try
        {
            $build = Get-SqlDscDatabaseEngineBuild -InstanceName $InstanceName -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($build.Status -ne 'Running')
        {
            $errorId = 'ASDDEB0001'
            $message = $script:localizedData.Assert_SqlDscDatabaseEngineBuild_NotRunning -f $InstanceName, $build.Status
        }
        elseif ($build.Version -ne $ExpectedVersion)
        {
            $errorId = 'ASDDEB0002'
            $message = $script:localizedData.Assert_SqlDscDatabaseEngineBuild_VersionMismatch -f
                $InstanceName, $ExpectedVersion, $build.Version
        }
        elseif ($ExpectedKB -and $build.KB -ne ('KB' + ($ExpectedKB -replace '^KB', '')))
        {
            $errorId = 'ASDDEB0003'
            $message = $script:localizedData.Assert_SqlDscDatabaseEngineBuild_KBMismatch -f
                $InstanceName, $ExpectedKB, $build.KB
        }
        elseif ($ExpectedServicingBranch -and $build.ServicingBranch -ne $ExpectedServicingBranch)
        {
            $errorId = 'ASDDEB0004'
            $message = $script:localizedData.Assert_SqlDscDatabaseEngineBuild_BranchMismatch -f
                $InstanceName, $ExpectedServicingBranch, $build.ServicingBranch
        }
        else
        {
            return
        }

        $errorParameters = @{
            Exception     = New-Exception -Message $message
            ErrorId       = $errorId
            ErrorCategory = 'InvalidResult'
            TargetObject  = $build
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }
}
