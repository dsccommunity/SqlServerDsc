<#
    .SYNOPSIS
        Tests whether an update applies to a running SQL Server build.

    .DESCRIPTION
        Checks the supported installation, package baseline, and servicing
        branch. The caller determines whether the target build is newer.

    .PARAMETER EngineBuild
        Specifies the build details of the running Database Engine instance.

    .PARAMETER Package
        Specifies the update package metadata.

    .PARAMETER AllowCumulativeUpdate
        Permits a move to CU servicing through a cumulative update.

    .EXAMPLE
        Test-SqlServerUpdateApplicability -EngineBuild $build -Package $package

        Determines whether the package applies on the current branch.

    .INPUTS
        None.

    .OUTPUTS
        `System.Boolean`

        Returns whether the package can apply to the engine build.
#>
function Test-SqlServerUpdateApplicability
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSObject]
        $EngineBuild,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSObject]
        $Package,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $AllowCumulativeUpdate
    )

    if ($EngineBuild.Status -ne 'Running' -or
        $false -ne $EngineBuild.IsClustered -or
        $EngineBuild.Version -isnot [System.Version] -or
        $EngineBuild.Version.Major -lt 14 -or
        $EngineBuild.Version.Revision -lt 0 -or
        $Package.Version -isnot [System.Version] -or
        $Package.Version.Revision -lt 0 -or
        $Package.BaselineVersion -isnot [System.Version] -or
        $Package.Architecture -ne 'amd64' -or
        $Package.Version.Major -ne $EngineBuild.Version.Major -or
        $Package.Version.Minor -ne $EngineBuild.Version.Minor -or
        $Package.BaselineVersion.Major -ne $EngineBuild.Version.Major -or
        $Package.BaselineVersion.Minor -ne $EngineBuild.Version.Minor -or
        $Package.BaselineVersion -gt $EngineBuild.Version -or
        $Package.BaselineVersion -ge $Package.Version)
    {
        return $false
    }

    switch ($EngineBuild.ServicingBranch)
    {
        { $_ -in @('Rtm', 'Gdr') }
        {
            # CU-branch security updates require a CU already installed.
            return ($Package.UpdateType -eq 'Gdr' -or ($AllowCumulativeUpdate -and $Package.UpdateType -eq 'CumulativeUpdate'))
        }

        'CumulativeUpdate'
        {
            return ($Package.UpdateType -in @('CumulativeUpdate', 'CumulativeUpdateGdr'))
        }
    }

    return $false
}
