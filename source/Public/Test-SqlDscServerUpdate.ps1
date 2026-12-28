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

    .PARAMETER Detailed
        Return the observed **Build**, the **TargetVersion** of any pending
        update, and the **ReasonCode** and **Reason** for the difference.
        Only **Build** has a value when the policy is satisfied. A failed
        read writes an error and returns no detailed result.

    .EXAMPLE
        Test-SqlDscServerUpdate -InstanceName 'MSSQLSERVER' -MinimumVersion '16.0.4135.4'

        Check the minimum without reading a repository.

    .EXAMPLE
        Test-SqlDscServerUpdate -InstanceName 'SQL' -Path 'C:\Approved' -MaximumVersion '16.0.4140.3'

        Check the current branch up to the approved build.

    .EXAMPLE
        Test-SqlDscServerUpdate -InstanceName 'SQL' -Path 'C:\Approved' -Package 'SQLServer2022-KB5042211-x64.exe'

        Check one approved package.

    .EXAMPLE
        Test-SqlDscServerUpdate -InstanceName 'SQL' -Path 'C:\Approved' -Detailed

        Explain why the instance needs an update without running Setup.

    .INPUTS
        `System.String`

        You can pipe instance names to this command.

    .OUTPUTS
        `System.Boolean`

        Returns true for each compliant instance.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        With **Detailed**, returns the observed build and policy assessment.
#>
function Test-SqlDscServerUpdate
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    [OutputType([System.Management.Automation.PSCustomObject])]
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
        $SourceCredential,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Detailed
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
            if (-not $Detailed)
            {
                return $false
            }

            return
        }

        if (-not $Detailed)
        {
            return $plan.Compliant
        }

        $targetVersion = $null
        $reason = $plan.Reason
        if ($plan.ReasonCode -eq 'InstalledVersion')
        {
            $targetVersion = $plan.Candidate.Version
            $reason = $script:localizedData.Test_SqlDscServerUpdate_NewerBuild -f $plan.Build.Version, $targetVersion
        }

        return [PSCustomObject] @{
            Build         = $plan.Build
            TargetVersion = $targetVersion
            ReasonCode    = $plan.ReasonCode
            Reason        = $reason
        }
    }
}
