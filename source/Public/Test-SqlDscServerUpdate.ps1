<#
    .SYNOPSIS
        Check the approved patch level of one SQL Server instance.

    .DESCRIPTION
        Compare the running build to the highest applicable package or a minimum build.
        The command reports a failed read as an error. Use ErrorAction Stop to distinguish it from drift.

    .PARAMETER InstanceName
        Specify the local Database Engine instance. Use MSSQLSERVER for the default instance.

    .PARAMETER Path
        Specify a local folder or UNC share with approved updates. Each check reads this folder again.
        Omit it only for a minimum build check.

    .PARAMETER Package
        Select one executable by file name in Path. Omit MinimumVersion and MaximumVersion.

    .PARAMETER MinimumVersion
        Set an inclusive four-part baseline. Omit Package. A newer eligible file can still apply.

    .PARAMETER MaximumVersion
        Limit the build you can install to this four-part version. Specify Path and omit Package.
        An instance above the limit stays at its current build.

    .PARAMETER ServicingPolicy
        Use CurrentBranch to stay on the installed branch. RTM stays on GDR servicing.
        Use Gdr for GDR-only servicing or CumulativeUpdate to permit the move to CU servicing.

    .PARAMETER BuildReferencePath
        Specify a local copy of the Microsoft SQL Server builds workbook for offline checks.

    .PARAMETER SourceCredential
        Supply a credential for the network share. Setup runs as the caller.

    .EXAMPLE
        Test-SqlDscServerUpdate -InstanceName 'MSSQLSERVER' -MinimumVersion '16.0.4135.4'

        Check the minimum without reading a repository.

    .EXAMPLE
        Test-SqlDscServerUpdate -InstanceName 'SQL' -Path 'C:\Approved' -MaximumVersion '16.0.4140.3'

        Check the current branch up to the approved build.

    .EXAMPLE
        Test-SqlDscServerUpdate -InstanceName 'SQL' -Path 'C:\Approved' -Package 'SQLServer2022-KB5042211-x64.exe'

        Check one approved package.

    .INPUTS
        `System.String`

        You can pipe instance names to this command.

    .OUTPUTS
        `System.Boolean`

        Returns true for each compliant instance.
#>
function Test-SqlDscServerUpdate
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $InstanceName,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Path,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Package,

        [Parameter()]
        [System.Version]
        $MinimumVersion,

        [Parameter()]
        [System.Version]
        $MaximumVersion,

        [Parameter()]
        [ValidateSet('CurrentBranch', 'Gdr', 'CumulativeUpdate')]
        [System.String]
        $ServicingPolicy = 'CurrentBranch',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $BuildReferencePath,

        [Parameter()]
        [System.Management.Automation.PSCredential]
        $SourceCredential
    )

    process
    {
        try
        {
            $plan = Resolve-SqlServerUpdate -Policy $PSBoundParameters -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return $false
        }

        return $plan.Compliant
    }
}
