[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }
}

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'

    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:dscModuleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:dscModuleName
}

AfterAll {
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')
}

Describe 'Install-SqlDscFailoverCluster Integration Tests' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') -Skip:((Get-Module -Name IntegrationMediaDownload) -and (Test-SqlIntegrationMediaFailure -MediaType 'SqlServer')) {
    <#
        Integration tests require a Windows Failover Cluster environment
        which is not available in the CI pipeline. Remove -Skip from the
        Context/It blocks and modify the configuration below when running
        locally with a cluster environment.
    #>

    BeforeAll {
        $script:clusterNetworkName = 'YOURCLUSTER01'
        $script:clusterIPAddresses = @(
            'IPv4;192.168.0.100;ClusterNetwork1;255.255.255.0'
        )

        $script:installParameters = @{
            AcceptLicensingTerms       = $true
            MediaPath                  = 'D:\'
            InstanceName               = 'YOURINSTANCE'
            Features                   = 'SQLENGINE'
            InstallSqlDataDir          = 'C:\Program Files\Microsoft SQL Server'
            SqlSysAdminAccounts        = "$env:USERDOMAIN\$env:USERNAME"
            FailoverClusterNetworkName = $script:clusterNetworkName
            FailoverClusterIPAddresses = $script:clusterIPAddresses
            Force                      = $true
            ErrorAction                = 'Stop'
        }
    }

    Context 'When installing SQL Server in a failover cluster' {
        It 'Should install SQL Server in the failover cluster' -Skip {
            Install-SqlDscFailoverCluster @script:installParameters
        }

        It 'Should have created the SQL Server cluster resource' -Skip {
            $clusterResource = Get-ClusterResource -Name "SQL Server ($($script:installParameters.InstanceName))" -ErrorAction 'SilentlyContinue'

            $clusterResource | Should-BeTruthy
        }

        It 'Should have the cluster resource in online state' -Skip {
            $clusterResource = Get-ClusterResource -Name "SQL Server ($($script:installParameters.InstanceName))" -ErrorAction 'SilentlyContinue'

            $clusterResource.State | Should-Be 'Online'
        }
    }

    Context 'When connecting to the clustered SQL Server instance' {
        It 'Should be able to connect to the instance' -Skip {
            $serverObject = Connect-SqlDscDatabaseEngine -ServerName $script:clusterNetworkName -InstanceName $script:installParameters.InstanceName

            $serverObject | Should-BeTruthy

            Disconnect-SqlDscDatabaseEngine -ServerObject $serverObject
        }
    }
}
