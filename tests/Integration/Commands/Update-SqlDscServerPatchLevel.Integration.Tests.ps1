[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Update-SqlDscServerPatchLevel' -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -notin @('CommandsCu', 'CommandsGdr')) {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'

        $parameters = @{
            InstanceName         = $env:SQLSERVICING_INSTANCE
            Path                 = $env:SQLSERVICING_APPROVED_PATH
            AcceptLicensingTerms = $true
            Force                = $true
            ErrorAction          = 'Stop'
        }
    }

    Context 'When the instance has CU1' -Skip:($env:SERVICING_SUITE -ne 'CommandsCu') {
        It 'Should install CU14 then accept its security update after approval' {
            Assert-MockSqlServerUpdate -ExpectedVersion '16.0.4003.1' -ExpectedKB 'KB5022375' -ExpectedBranch 'CumulativeUpdate' -ErrorAction 'Stop'

            $cu = Save-MockSqlServerUpdatePackage -KB 'KB5038325' -ErrorAction 'Stop'
            Copy-Item -LiteralPath $cu.FullName -Destination $parameters.Path -ErrorAction 'Stop'
            $null = Update-SqlDscServerPatchLevel @parameters -WhatIf

            $result = Update-SqlDscServerPatchLevel @parameters -MaximumVersion '16.0.4135.4'
            $expected = @{
                ExpectedVersion   = '16.0.4135.4'
                ExpectedKB        = 'KB5038325'
                ExpectedBranch    = 'CumulativeUpdate'
            }

            Assert-MockSqlServerUpdate @expected -Result $result -ErrorAction 'Stop'
            $result.PreviousVersion | Should-Be ([System.Version] '16.0.4003.1')
            $result.InstalledVersion | Should-Be ([System.Version] '16.0.4135.4')
            (Update-SqlDscServerPatchLevel @parameters).Status | Should-Be 'AlreadyInstalled'

            $security = Save-MockSqlServerUpdatePackage -KB 'KB5042578' -ErrorAction 'Stop'
            Copy-Item -LiteralPath $security.FullName -Destination $parameters.Path -ErrorAction 'Stop'
            (Update-SqlDscServerPatchLevel @parameters -MaximumVersion '16.0.4135.4').Status | Should-Be 'AlreadyInstalled'

            $result = Update-SqlDscServerPatchLevel @parameters
            Assert-MockSqlServerUpdate -ExpectedVersion '16.0.4140.3' -ExpectedKB 'KB5042578' -ExpectedBranch 'CumulativeUpdate' -Result $result -ErrorAction 'Stop'
            $result.PreviousVersion | Should-Be ([System.Version] '16.0.4135.4')
            (Update-SqlDscServerPatchLevel @parameters).Status | Should-Be 'AlreadyInstalled'
        }
    }

    Context 'When the instance has no CU' -Skip:($env:SERVICING_SUITE -ne 'CommandsGdr') {
        It 'Should stay on the GDR branch with a higher CU in the same folder' {
            Assert-MockSqlServerUpdate -ExpectedVersion '16.0.1000.6' -ExpectedBranch 'Rtm' -ErrorAction 'Stop'

            foreach ($number in @('KB5038325', 'KB5042211'))
            {
                $file = Save-MockSqlServerUpdatePackage -KB $number -ErrorAction 'Stop'
                Copy-Item -LiteralPath $file.FullName -Destination $parameters.Path -ErrorAction 'Stop'
            }

            $result = Update-SqlDscServerPatchLevel @parameters
            Assert-MockSqlServerUpdate -ExpectedVersion '16.0.1125.1' -ExpectedKB 'KB5042211' -ExpectedBranch 'Gdr' -Result $result -ErrorAction 'Stop'
            $result.PreviousVersion | Should-Be ([System.Version] '16.0.1000.6')
            (Update-SqlDscServerPatchLevel @parameters -ServicingPolicy 'Gdr').Status | Should-Be 'AlreadyInstalled'
        }
    }
}
