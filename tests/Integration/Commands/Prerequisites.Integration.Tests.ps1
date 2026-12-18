[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    Import-Module -Name (Join-Path $PSScriptRoot '../../TestHelpers/IntegrationMediaReadiness.psm1') -ErrorAction 'Stop'
}

# CSpell: ignore Remoting
Describe 'Prerequisites' {
    Context 'Create required local Windows users' -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025', 'Integration_PowerBI', 'Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
        BeforeAll {
            $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        }

        It 'Should create SqlInstall user' {
            $user = New-LocalUser -Name 'SqlInstall' -Password $password -FullName 'SQL Install User' -Description 'User for SQL installation.'

            $user.Name | Should-Be 'SqlInstall'
            (Get-LocalUser -Name 'SqlInstall').Name | Should-Be 'SqlInstall'
        }

        It 'Should create SqlAdmin user' {
            $user = New-LocalUser -Name 'SqlAdmin' -Password $password -FullName 'SQL Admin User' -Description 'User for SQL administration.'

            $user.Name | Should-Be 'SqlAdmin'
            (Get-LocalUser -Name 'SqlAdmin').Name | Should-Be 'SqlAdmin'
        }

        It 'Should create SqlIntegrationTest user' {
            $user = New-LocalUser -Name 'SqlIntegrationTest' -Password $password -FullName 'SQL Integration Test User' -Description 'User for SQL integration testing.'

            $user.Name | Should-Be 'SqlIntegrationTest'
            (Get-LocalUser -Name 'SqlIntegrationTest').Name | Should-Be 'SqlIntegrationTest'
        }
    }

    Context 'Should create required local Windows service accounts' -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025', 'Integration_PowerBI', 'Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
        BeforeAll {
            $password = ConvertTo-SecureString -String 'yig-C^Equ3' -AsPlainText -Force
        }

        It 'Should create svc-SqlPrimary user' {
            $user = New-LocalUser -Name 'svc-SqlPrimary' -Password $password -FullName 'svc-SqlPrimary' -Description 'Runs the SQL Server service.'

            $user.Name | Should-Be 'svc-SqlPrimary'
            (Get-LocalUser -Name 'svc-SqlPrimary').Name | Should-Be 'svc-SqlPrimary'
        }

        It 'Should create svc-SqlAgentPri user' {
            $user = New-LocalUser -Name 'svc-SqlAgentPri' -Password $password -FullName 'svc-SqlAgentPri' -Description 'Runs the SQL Server Agent service.'

            $user.Name | Should-Be 'svc-SqlAgentPri'
            (Get-LocalUser -Name 'svc-SqlAgentPri').Name | Should-Be 'svc-SqlAgentPri'
        }

        It 'Should create svc-SqlSecondary user' {
            $user = New-LocalUser -Name 'svc-SqlSecondary' -Password $password -FullName 'svc-SqlSecondary' -Description 'Runs the SQL Server service.'

            $user.Name | Should-Be 'svc-SqlSecondary'
            (Get-LocalUser -Name 'svc-SqlSecondary').Name | Should-Be 'svc-SqlSecondary'
        }

        It 'Should create svc-SqlAgentSec user' {
            $user = New-LocalUser -Name 'svc-SqlAgentSec' -Password $password -FullName 'svc-SqlAgentSec' -Description 'Runs the SQL Server Agent service.'

            $user.Name | Should-Be 'svc-SqlAgentSec'
            (Get-LocalUser -Name 'svc-SqlAgentSec').Name | Should-Be 'svc-SqlAgentSec'
        }

        It 'Should create svc-RS user' -Tag @('Integration_PowerBI', 'Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
            $user = New-LocalUser -Name 'svc-RS' -Password $password -FullName 'svc-RS' -Description 'Runs the Reporting Services service.'

            $user.Name | Should-Be 'svc-RS'
            (Get-LocalUser -Name 'svc-RS').Name | Should-Be 'svc-RS'
        }
    }

    Context 'Create required local Windows groups' -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025', 'Integration_PowerBI', 'Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
        It 'Should create SqlIntegrationTestGroup group' {
            $group = New-LocalGroup -Name 'SqlIntegrationTestGroup' -Description 'Local Windows group for SQL integration testing.'

            $group.Name | Should-Be 'SqlIntegrationTestGroup'
            (Get-LocalGroup -Name 'SqlIntegrationTestGroup').Name | Should-Be 'SqlIntegrationTestGroup'
        }
    }

    Context 'Add local Windows users to local groups' -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025', 'Integration_PowerBI') {
        It 'Should add SqlInstall to local administrator group' {
            # Add user to local administrator group
            Add-LocalGroupMember -Group 'Administrators' -Member 'SqlInstall'

            # Verify if user is part of local administrator group
            $adminGroup = Get-LocalGroup -Name 'Administrators'
            $adminGroupMembers = Get-LocalGroupMember -Group $adminGroup
            $adminGroupMembers.Name | Should-ContainCollection ('{0}\SqlInstall' -f (Get-ComputerName))
        }

        It 'Should add SqlIntegrationTest to SqlIntegrationTestGroup group' {
            # Add user to the local group
            Add-LocalGroupMember -Group 'SqlIntegrationTestGroup' -Member 'SqlIntegrationTest'

            # Verify if user is part of the local group
            $testGroup = Get-LocalGroup -Name 'SqlIntegrationTestGroup'
            $testGroupMembers = Get-LocalGroupMember -Group $testGroup
            $testGroupMembers.Name | Should-ContainCollection ('{0}\SqlIntegrationTest' -f (Get-ComputerName))
        }
    }

    Context 'When checking SQL Server media' {
        It 'Should have a completed SQL Server ISO' -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025', 'Integration_PowerBI', 'Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
            $script:mediaFile = Get-Item -LiteralPath $env:IsoImagePath -ErrorAction 'Stop'
            $mediaFile.Extension | Should-Be '.iso'
            $mediaFile.Length | Should-BeGreaterThan 0
        }
    }

    Context 'Mount SQL Server media' -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025', 'Integration_PowerBI', 'Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
        It 'Should mount the media to a drive letter' {
            Write-Verbose -Message ('Mounting SQL Server media "{0}" ({1} bytes).' -f $script:mediaFile.Name, $script:mediaFile.Length) -Verbose

            $mountedImage = Mount-DiskImage -ImagePath $script:mediaFile

            if ($null -eq $mountedImage)
            {
                Write-Verbose -Message 'Mount-DiskImage returned no image object.' -Verbose
            }
            elseif ($mountedImage -is [Microsoft.Management.Infrastructure.CimInstance])
            {
                Write-Verbose -Message ('Mount-DiskImage: Attached={0}; DevicePath="{1}".' -f $mountedImage.Attached, $mountedImage.DevicePath) -Verbose
            }
            else
            {
                Write-Verbose -Message ('Mount-DiskImage returned an unexpected type: {0}.' -f $mountedImage.GetType().FullName) -Verbose
            }

            $mountedImage | Should-HaveType 'Microsoft.Management.Infrastructure.CimInstance'

            # Attachment can complete before volume discovery and setup media access.
            $mediaVolume = Wait-SqlIntegrationMediaVolume -DiskImage $mountedImage -Verbose

            $env:IsoDriveLetter = $mediaVolume.DriveLetter
            $env:IsoDriveLetter | Should-BeTruthy

            $env:IsoDrivePath = $mediaVolume.DrivePath

            $env:IsoDrivePath | Should-Be ('{0}:\' -f $env:IsoDriveLetter)
        }

        It 'Should have set environment variable for drive letter' {
            $env:IsoDriveLetter | Should-BeTruthy
        }

        It 'Should have set environment variable for drive path' {
            $env:IsoDrivePath | Should-Be ('{0}:\' -f $env:IsoDriveLetter)
        }
    }

    Context 'When checking the SqlServer module prerequisites' {
        It 'Should have the minimum required version of Microsoft.PowerShell.PSResourceGet' -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025', 'Integration_PowerBI', 'Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
            $module = Get-Module -Name 'Microsoft.PowerShell.PSResourceGet' -ListAvailable

            $module.Count | Should-BeGreaterThanOrEqual 1
            #$module.Version -ge '1.0.4.1' | Should -BeTrue
        }

        It 'Should have a resource repository PSGallery with correct URI' -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025', 'Integration_PowerBI', 'Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
            $resourceRepository = Get-PSResourceRepository -Name 'PSGallery'

            $resourceRepository | Should-BeCollection -Count 1
            $resourceRepository.Uri | Should-Be 'https://www.powershellgallery.com/api/v2'
        }

        It 'Should have SqlServer module version 21.1.18256 available' -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019') {
            $module = Get-Module -Name 'SqlServer' -ListAvailable

            $module | Should-BeCollection -Count 1
            $module.Version -eq '21.1.18256' | Should-BeTrue
        }

        It 'Should have SqlServer module version 22.2.0 available' -Tag @('Integration_SQL2022', 'Integration_PowerBI', 'Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
            $module = Get-Module -Name 'SqlServer' -ListAvailable

            $module | Should-BeCollection -Count 1
            $module.Version -eq '22.2.0' | Should-BeTrue
        }

        It 'Should have SqlServer module version 22.4.5.1 available' -Tag @('Integration_SQL2025') {
            $module = Get-Module -Name 'SqlServer' -ListAvailable

            $module | Should-BeCollection -Count 1
            $module.Version -eq '22.4.5.1' | Should-BeTrue
        }
    }

    Context 'Test PS Remoting to localhost' -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025', 'Integration_PowerBI', 'Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
        It 'Should successfully run a command on localhost using PS Remoting' {
            # This is a simple test to verify that PS Remoting is working.
            # TODO: This fails on Appveyor, but works locally when debugging on AppVeyor. Investigate why.
            $result = Invoke-Command -ComputerName 'localhost' -ScriptBlock { 1 } -ErrorAction 'Stop'

            $result | Should-Be 1
        }
    }

    Context 'Ensure TLS 1.2 is enabled' -Tag @('Integration_SQL2025') {
        # SQL Server 2025 installation can fail when TLS 1.2 is disabled:
        # https://learn.microsoft.com/en-us/sql/sql-server/sql-server-2025-known-issues?view=sql-server-ver17#sql-server-2025-installation-fails-when-tls-12-is-disabled
        It 'Should have TLS 1.2 enabled on the node' -Tag @('Integration_SQL2025') {
            # Test-TlsProtocol returns $true when the protocol is enabled.
            # Assert for both Server and Client registry keys.
            (Test-TlsProtocol -Protocol 'Tls12') | Should-BeTrue
            (Test-TlsProtocol -Protocol 'Tls12' -Client) | Should-BeTrue
        }
    }

    Context 'When checking Reporting Services media' {
        It 'Should have a completed Reporting Services installer' -Tag @('Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS', 'Integration_PowerBI') {
            $fileName = if ($env:TEST_CONFIGURATION -eq 'Integration_PowerBI') { 'PowerBIReportServer.exe' } else { 'SQLServerReportingServices.exe' }
            $mediaFile = Get-Item -LiteralPath (Join-Path -Path (Get-TemporaryFolder) -ChildPath $fileName) -ErrorAction 'Stop'
            $mediaFile.Length | Should-BeGreaterThan 0
        }
    }




}
