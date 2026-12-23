<#
    .SYNOPSIS
        Assert that the bound parameters are set as required

    .DESCRIPTION
        Assert that required parameters has been specified, and throws an exception if not.

    .PARAMETER Property
       A hashtable containing the parameters to evaluate. Normally this is set to
       $PSBoundParameters.

    .PARAMETER SetupAction
       A string value representing the setup action that is gonna be executed.

    .EXAMPLE
        Assert-SetupActionProperties -Property $PSBoundParameters -SetupAction 'Install'

        Throws an exception if the bound parameters are not in the correct state.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .NOTES
        This function is used by the command Invoke-SetupAction to verify that
        the bound parameters are in the required state.
#>
function Assert-SetupActionProperties
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'The command uses plural noun to describe that it contain a collection of asserts.')]
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Collections.Hashtable]
        $Property,

        [Parameter(Mandatory = $true)]
        [System.String]
        $SetupAction
    )

    $setupExecutableFileVersion = $null

    <#
        Assumes that the MediaPath parameter is always specified as this should
        only be called internally by Invoke-SetupAction that have MediaPath as a
        mandatory parameter.
    #>
    try
    {
        $setupExecutableFileVersion = $Property.MediaPath |
            Join-Path -ChildPath 'setup.exe' -ErrorAction 'Stop' |
            Get-FileVersion -ErrorAction 'Stop'

        if ($Property.ContainsKey('Features'))
        {
            $Property.Features |
                Assert-Feature -ProductVersion $setupExecutableFileVersion.ProductVersion -ErrorAction 'Stop'
        }

        # If one of the properties PBStartPortRange and PBEndPortRange are specified, then both must be specified.
        $assertParameters = @('PBStartPortRange', 'PBEndPortRange')

        $assertRequiredCommandParameterParameters = @{
            BoundParameterList = $Property
            RequiredParameter  = $assertParameters
            IfParameterPresent = $assertParameters
        }

        Assert-BoundParameter @assertRequiredCommandParameterParameters -ErrorAction 'Stop'

        # The parameter UseSqlRecommendedMemoryLimits is mutually exclusive to SqlMinMemory and SqlMaxMemory.
        Assert-BoundParameter -BoundParameterList $Property -MutuallyExclusiveList1 @(
            'UseSqlRecommendedMemoryLimits'
        ) -MutuallyExclusiveList2 @(
            'SqlMinMemory'
            'SqlMaxMemory'
        ) -ErrorAction 'Stop'

        # If Role is set to SPI_AS_NewFarm then the specific parameters are required.
        if ($Property.ContainsKey('Role') -and $Property.Role -eq 'SPI_AS_NewFarm')
        {
            Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @(
                'FarmAccount'
                'FarmPassword'
                'Passphrase'
                'FarmAdminiPort' # cspell: disable-line
            ) -ErrorAction 'Stop'
        }

        # If the parameter SecurityMode is set to 'SQL' then the parameter SAPwd is required.
        if ($Property.ContainsKey('SecurityMode') -and $Property.SecurityMode -eq 'SQL')
        {
            Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @('SAPwd') -ErrorAction 'Stop'
        }

        # If the parameter FileStreamLevel is set and is greater or equal to 2 then the parameter FileStreamShareName is required.
        if ($Property.ContainsKey('FileStreamLevel') -and $Property.FileStreamLevel -ge 2)
        {
            Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @('FileStreamShareName') -ErrorAction 'Stop'
        }

        # If a *SvcAccount is specified then the accompanying *SvcPassword must be set unless it is a (global) managed service account, virtual account, or a built-in account.
        $accountProperty = @(
            'PBEngSvcAccount'
            'PBDMSSvcAccount' # cSpell: disable-line
            'AgtSvcAccount'
            'ASSvcAccount'
            'FarmAccount'
            'SqlSvcAccount'
            'ISSvcAccount'
            'RSSvcAccount'
        )

        foreach ($currentAccountProperty in $accountProperty)
        {
            if ($currentAccountProperty -in $Property.Keys)
            {
                # If not (global) managed service account, virtual account, or a built-in account.
                if ((Test-AccountRequirePassword -Name $Property.$currentAccountProperty -ErrorAction 'Stop'))
                {
                    $assertPropertyName = $currentAccountProperty -replace 'Account', 'Password'

                    Assert-BoundParameter -BoundParameterList $Property -RequiredParameter $assertPropertyName -ErrorAction 'Stop'
                }
            }
        }

        # If feature AzureExtension is specified then the all the Azure* parameters must be set (except AzureArcProxy).
        if ($Property.ContainsKey('Features') -and $Property.Features -contains 'AZUREEXTENSION') # cSpell: disable-line
        {
            Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @(
                'AzureSubscriptionId'
                'AzureResourceGroup'
                'AzureRegion'
                'AzureTenantId'
                'AzureServicePrincipal'
                'AzureServicePrincipalSecret'
                'ProductCoveredBySA'
            ) -ErrorAction 'Stop'
        }

        if ($SetupAction -in @('CompleteImage'))
        {
            # If feature is SQLENGINE, then InstanceId, SqlSvcAccount and AgtSvcAccount are mandatory.
            if ($Property.ContainsKey('Features') -and $Property.Features -contains 'SQLENGINE')
            {
                Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @(
                    'InstanceId'
                    'SqlSvcAccount'
                    'AgtSvcAccount'
                ) -ErrorAction 'Stop'
            }
        }

        if ($SetupAction -in @('PrepareImage'))
        {
            # If feature is SQLENGINE, then InstanceId is mandatory.
            if ($Property.ContainsKey('Features') -and $Property.Features -contains 'SQLENGINE')
            {
                Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @(
                    'InstanceId'
                ) -ErrorAction 'Stop'
            }
        }

        if ($SetupAction -in @('InstallFailoverCluster', 'PrepareFailoverCluster', 'AddNode'))
        {
            # If feature is SQLENGINE, then for specified setup actions the parameter AgtSvcAccount is mandatory.
            if ($Property.ContainsKey('Features') -and $Property.Features -contains 'SQLENGINE')
            {
                Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @('AgtSvcAccount') -ErrorAction 'Stop'
            }

            # The parameter ASSvcAccount is mandatory if feature AS is installed and setup action is InstallFailoverCluster, PrepareFailoverCluster, or AddNode.
            if ($Property.ContainsKey('Features') -and $Property.Features -contains 'AS')
            {
                Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @('ASSvcAccount') -ErrorAction 'Stop'
            }

            # The parameter SqlSvcAccount is mandatory if feature SQLENGINE is installed and setup action is InstallFailoverCluster, PrepareFailoverCluster, or AddNode.
            if ($Property.ContainsKey('Features') -and $Property.Features -contains 'SQLENGINE')
            {
                Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @('SqlSvcAccount') -ErrorAction 'Stop'
            }

            # The parameter ISSvcAccount is mandatory if feature IS is installed and setup action is InstallFailoverCluster, PrepareFailoverCluster, or AddNode.
            if ($Property.ContainsKey('Features') -and $Property.Features -contains 'IS')
            {
                Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @('ISSvcAccount') -ErrorAction 'Stop'
            }

            if ($Property.ContainsKey('Features') -and $Property.Features -contains 'RS')
            {
                Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @('RSSvcAccount') -ErrorAction 'Stop'
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    # The ASServerMode value PowerPivot is not allowed when parameter set is InstallFailoverCluster or CompleteFailoverCluster.
    if ($SetupAction -in ('InstallFailoverCluster', 'CompleteFailoverCluster'))
    {
        if ($Property.ContainsKey('ASServerMode') -and $Property.ASServerMode -eq 'PowerPivot')
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.InstallSqlServerProperties_ASServerModeInvalidValue -f $SetupAction)
                ErrorId       = 'ASAP0001'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = 'Command parameters'
            }

            $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
        }
    }

    # The ASServerMode value PowerPivot is not allowed when parameter set is InstallFailoverCluster or CompleteFailoverCluster.
    if ($SetupAction -in ('AddNode'))
    {
        if ($Property.ContainsKey('RsInstallMode') -and $Property.RsInstallMode -ne 'FilesOnlyMode')
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.InstallSqlServerProperties_RsInstallModeInvalidValue -f $SetupAction)
                ErrorId       = 'ASAP0002'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = 'Command parameters'
            }

            $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
        }
    }

    try
    {
        if ($SetupAction -in ('Install'))
        {
            if ($Property.ContainsKey('Features') -and $Property.Features -contains 'SQLENGINE')
            {
                Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @(
                    'SqlSysAdminAccounts'
                ) -ErrorAction 'Stop'
            }

            if ($Property.ContainsKey('Features') -and $Property.Features -contains 'AS')
            {
                Assert-BoundParameter -BoundParameterList $Property -RequiredParameter @(
                    'ASSysAdminAccounts'
                ) -ErrorAction 'Stop'
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    # The parameter AllowDqRemoval is only allowed for SQL Server 2025 (17.x) and later versions.
    if ($Property.ContainsKey('AllowDqRemoval'))
    {
        $majorVersion = $setupExecutableFileVersion.ProductVersion.Split('.')[0]

        if ([System.Int32] $majorVersion -lt 17)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.InstallSqlServerProperties_AllowDqRemovalInvalidVersion -f $majorVersion)
                ErrorId       = 'ASAP0003'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = 'Command parameters'
            }

            $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
        }
    }
}
