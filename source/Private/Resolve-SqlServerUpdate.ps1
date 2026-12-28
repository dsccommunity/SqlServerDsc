<#
    .SYNOPSIS
        Resolve the patch policy for one local instance.

    .DESCRIPTION
        Use the same offline selection rules for compliance and installation.
        A known prerequisite failure leaves the plan without an installable package.

    .PARAMETER Policy
        Supply the bound parameters of the compliance or update command.

    .EXAMPLE
        Resolve-SqlServerUpdate -Policy @{ InstanceName = 'SQL'; MinimumVersion = [System.Version] '16.0.4135.4' }

        Check a baseline without a repository.

    .INPUTS
        None.

    .OUTPUTS
        `System.Collections.Hashtable`

        Returns the observed build, compliance, selected package and blocking reason.
#>
function Resolve-SqlServerUpdate
{
    [CmdletBinding()]
    [OutputType([System.Collections.Hashtable])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Collections.IDictionary]
        $Policy
    )

    try
    {
        $build = Get-SqlDscDatabaseEngineBuild -InstanceName $Policy.InstanceName -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    $plan = @{
        Build      = $build
        Compliant  = $false
        Candidate  = $null
        ReasonCode = $null
        Reason     = $null
    }

    $minimum = $Policy['MinimumVersion']
    $maximum = $Policy['MaximumVersion']
    $pin = $Policy['Package']
    $path = $Policy['Path']
    $branch = $Policy['ServicingPolicy']
    if (-not $branch)
    {
        $branch = 'CurrentBranch'
    }

    if ((-not $path -and (-not $minimum -or $maximum -or $pin)) -or
        ($pin -and ($minimum -or $maximum -or $pin -notmatch '^[^\\/:*?"<>|]+\.exe$')) -or
        ($minimum -and $minimum.Revision -lt 0) -or ($maximum -and $maximum.Revision -lt 0) -or
        ($minimum -and $maximum -and $minimum -gt $maximum))
    {
        $errorParameters = @{
            Exception     = New-Exception -Message $script:localizedData.Resolve_SqlServerUpdate_InvalidPolicy
            ErrorId       = 'RSSU0001'
            ErrorCategory = 'InvalidArgument'
            TargetObject  = $Policy.InstanceName
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }

    if ($build.Status -in @('Absent', 'Stopped'))
    {
        $plan.ReasonCode = 'Status'
        $plan.Reason = $script:localizedData.Resolve_SqlServerUpdate_NotRunning -f $Policy.InstanceName, $build.Status
        return $plan
    }

    $onCu = $build.ServicingBranch -eq 'CumulativeUpdate'
    $allowCu = $branch -eq 'CumulativeUpdate'
    if ($build.Status -ne 'Running' -or $build.Version.Major -lt 14 -or $false -ne $build.IsClustered -or
        $build.ServicingBranch -notin @('Rtm', 'Gdr', 'CumulativeUpdate') -or ($onCu -and $branch -eq 'Gdr'))
    {
        $message = $script:localizedData.Resolve_SqlServerUpdate_Unsupported -f @(
            $Policy.InstanceName, $build.ServicingBranch, $branch
        )

        $errorParameters = @{
            Exception     = New-Exception -Message $message
            ErrorId       = 'RSSU0002'
            ErrorCategory = 'InvalidOperation'
            TargetObject  = $Policy.InstanceName
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }

    $source = @{
        ErrorAction = 'Stop'
    }

    foreach ($name in @('SourceCredential', 'BuildReferencePath'))
    {
        if ($Policy[$name])
        {
            $source[$name] = $Policy[$name]
        }
    }

    $highest = $null
    $unknownFile = $null
    try
    {
        $files = if ($pin)
        {
            $filePath = [System.IO.Path]::Combine($path, $pin)
            Get-SqlDscServerUpdatePackage -FilePath $filePath @source
        }
        elseif ($path)
        {
            Find-SqlDscServerUpdatePackage -Path $path @source
        }

        foreach ($file in $files)
        {
            if (-not $file.Version -or ($file.Version.Major -eq $build.Version.Major -and
                ($file.UpdateType -notin @('Gdr', 'CumulativeUpdate', 'CumulativeUpdateGdr') -or
                -not $file.BaselineVersion -or -not $file.Architecture)))
            {
                $unknownFile = $file
                break
            }

            $applicabilityParameters = @{
                EngineBuild           = $build
                Package               = $file
                AllowCumulativeUpdate = $allowCu
                ErrorAction           = 'Stop'
            }

            $applicable = Test-SqlServerUpdateApplicability @applicabilityParameters
            if (-not $applicable -or ($allowCu -and $file.UpdateType -eq 'Gdr'))
            {
                continue
            }

            if ($file.Version -gt $highest)
            {
                $highest = $file.Version
            }

            if (($minimum -and $file.Version -lt $minimum) -or ($maximum -and $file.Version -gt $maximum))
            {
                continue
            }

            if (-not $plan.Candidate -or $file.Version -gt $plan.Candidate.Version)
            {
                $plan.Candidate = $file
            }
        }
    }
    catch [System.Management.Automation.ItemNotFoundException]
    {
        if ($pin -and [System.IO.Path]::GetFileName($_.TargetObject) -eq $pin)
        {
            $plan.ReasonCode = 'Package'
            $plan.Reason = $script:localizedData.Resolve_SqlServerUpdate_MissingPackage -f $filePath
            return $plan
        }

        $PSCmdlet.ThrowTerminatingError($_)
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    if ($unknownFile)
    {
        $pin = $unknownFile.FilePath
    }

    if ($unknownFile -or ($pin -and -not $plan.Candidate))
    {
        $message = $script:localizedData.Resolve_SqlServerUpdate_Ineligible -f $pin
        $errorParameters = @{
            Exception     = New-Exception -Message $message
            ErrorId       = 'RSSU0004'
            ErrorCategory = 'InvalidData'
            TargetObject  = $pin
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }

    $onTargetBranch = -not $allowCu -or $onCu
    if ($onTargetBranch -and $maximum -and $build.Version -gt $maximum)
    {
        Write-Warning -Message ($script:localizedData.Resolve_SqlServerUpdate_AboveMaximum -f $build.Version, $maximum)
    }

    if ($plan.Candidate -and $plan.Candidate.Version -gt $build.Version)
    {
        $plan.ReasonCode = 'InstalledVersion'
        return $plan
    }

    $plan.Compliant = $onTargetBranch -and (-not $minimum -or $build.Version -ge $minimum)
    if (-not $plan.Compliant)
    {
        if (-not $highest)
        {
            $highest = $script:localizedData.Resolve_SqlServerUpdate_None
        }

        if ($onTargetBranch)
        {
            $plan.ReasonCode = 'MinimumVersion'
            $plan.Reason = $script:localizedData.Resolve_SqlServerUpdate_NoCandidate -f $build.Version, $minimum, $highest
        }
        else
        {
            $plan.ReasonCode = 'ServicingPolicy'
            $plan.Reason = $script:localizedData.Resolve_SqlServerUpdate_NeedsCu -f $build.ServicingBranch, $build.Version
        }

        Write-Warning -Message $plan.Reason
    }

    return $plan
}
