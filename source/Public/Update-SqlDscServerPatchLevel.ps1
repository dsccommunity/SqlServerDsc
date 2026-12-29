<#
    .SYNOPSIS
        Apply the highest approved update to one local SQL Server instance.

    .DESCRIPTION
        Check the running instance and the current contents of the approved folder.
        Install at most one applicable update and return the Setup result.
        SQL Server services can restart. Prepare a manual recovery plan.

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

    .PARAMETER AcceptLicensingTerms
        Accept the SQL Server license terms. Installation requires this switch.

    .PARAMETER Force
        Suppress the confirmation prompt unless you explicitly request confirmation.

    .EXAMPLE
        Update-SqlDscServerPatchLevel -InstanceName 'SQL' -Path 'C:\Approved' -ServicingPolicy CumulativeUpdate -WhatIf

        Preview a transition to CU servicing.

    .EXAMPLE
        Update-SqlDscServerPatchLevel -InstanceName 'SQL' -Path 'C:\Approved' -MaximumVersion '16.0.4140.3' -AcceptLicensingTerms

        Install the newest applicable update up to the approved version.

    .EXAMPLE
        Update-SqlDscServerPatchLevel -InstanceName 'SQL' -Path 'C:\Approved' -Package 'SQLServer2022-KB5042211-x64.exe' -AcceptLicensingTerms

        Select a single file on the current branch.

    .INPUTS
        `System.String`

        You can pipe instance names to this command.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Returns the previous, target and observed builds, status, exit code, reboot requirement and log path.
#>
function Update-SqlDscServerPatchLevel
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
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
        $AcceptLicensingTerms,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    begin
    {
        if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
        {
            $ConfirmPreference = 'None'
        }

        $stopForReboot = $false
    }

    process
    {
        if ($stopForReboot)
        {
            return
        }

        try
        {
            $plan = Resolve-SqlServerUpdate -Policy $PSBoundParameters -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($plan.Compliant)
        {
            $target = $plan.Build.Version
            if ($plan.Candidate)
            {
                $target = $plan.Candidate.Version
            }

            return [PSCustomObject] @{
                InstanceName     = $InstanceName
                PreviousVersion  = $plan.Build.Version
                TargetVersion    = $target
                InstalledVersion = $plan.Build.Version
                Status           = 'AlreadyInstalled'
                ExitCode         = $null
                RebootRequired   = $false
                LogPath          = $null
            }
        }

        if ($plan.Reason)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message $plan.Reason
                ErrorId       = 'USDSPL0002'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = $InstanceName
            }

            $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
        }

        $candidate = $plan.Candidate
        $descriptionMessage = $script:localizedData.Update_SqlDscServerPatchLevel_ShouldProcessDescription -f @(
            $InstanceName, $candidate.Version, $candidate.FilePath
        )
        $confirmationMessage = $script:localizedData.Update_SqlDscServerPatchLevel_ShouldProcessConfirmation -f $InstanceName, $candidate.Version
        $captionMessage = $script:localizedData.Update_SqlDscServerPatchLevel_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            if (-not $AcceptLicensingTerms)
            {
                $errorParameters = @{
                    Exception     = New-Exception -Message $script:localizedData.Update_SqlDscServerPatchLevel_License
                    ErrorId       = 'USDSPL0001'
                    ErrorCategory = 'InvalidArgument'
                    TargetObject  = $InstanceName
                }

                $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
            }

            $installParameters = @{
                InstanceName          = $InstanceName
                FilePath              = $candidate.FilePath
                ExpectedVersion       = $candidate.Version
                AllowCumulativeUpdate = $ServicingPolicy -eq 'CumulativeUpdate'
                AcceptLicensingTerms  = $true
                Force                 = $true
                ErrorAction           = 'Stop'
            }

            foreach ($name in @('SourceCredential', 'BuildReferencePath'))
            {
                if ($PSBoundParameters.ContainsKey($name))
                {
                    $installParameters[$name] = $PSBoundParameters[$name]
                }
            }

            try
            {
                $result = Install-SqlDscServerUpdatePackage @installParameters
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            $stopForReboot = $result.RebootRequired -or $result.ExitCode -in @(1641, 3010)
            return $result
        }
    }
}
