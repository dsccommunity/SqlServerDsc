[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Update-SqlDscServerPatchLevel' -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SUITE -notin @('CommandsCu', 'CommandsGdr')) {
    BeforeAll {
        $parameters = @{
            InstanceName         = $env:SQLSERVICING_INSTANCE
            Path                 = $env:SQLSERVICING_APPROVED_PATH
            AcceptLicensingTerms = $true
            Force                = $true
            ErrorAction          = 'Stop'
        }

        $verifyUpdate = "$PSScriptRoot/Scripts/Assert-CISqlServerUpdate.ps1"
        $saveFixture = "$PSScriptRoot/Scripts/Save-CISqlServerUpdatePackage.ps1"
    }

    Context 'When the instance has CU1' -Skip:($env:SQLSERVICING_SCENARIO -ne 'Cu') {
        It 'Should install CU14 then accept its security update after approval' {
            & $verifyUpdate -ExpectedVersion '16.0.4003.1' -ExpectedKB 'KB5022375' -ExpectedBranch 'CumulativeUpdate'

            $cu = & $saveFixture -KB 'KB5038325'
            Copy-Item -LiteralPath $cu.FullName -Destination $parameters.Path -ErrorAction 'Stop'
            $null = Update-SqlDscServerPatchLevel @parameters -WhatIf

            $result = Update-SqlDscServerPatchLevel @parameters -MaximumVersion '16.0.4135.4'
            $expected = @{
                ExpectedVersion   = '16.0.4135.4'
                ExpectedKB        = 'KB5038325'
                ExpectedBranch    = 'CumulativeUpdate'
                RemainingCoverage = 'Verify CU14, repeat enforcement and install CU14 + GDR'
            }

            & $verifyUpdate @expected -Result $result
            $result.PreviousVersion | Should-Be ([System.Version] '16.0.4003.1')
            $result.InstalledVersion | Should-Be ([System.Version] '16.0.4135.4')
            (Update-SqlDscServerPatchLevel @parameters).Status | Should-Be 'AlreadyInstalled'

            $security = & $saveFixture -KB 'KB5042578'
            Copy-Item -LiteralPath $security.FullName -Destination $parameters.Path -ErrorAction 'Stop'
            (Update-SqlDscServerPatchLevel @parameters -MaximumVersion '16.0.4135.4').Status | Should-Be 'AlreadyInstalled'

            $result = Update-SqlDscServerPatchLevel @parameters
            & $verifyUpdate -ExpectedVersion '16.0.4140.3' -ExpectedKB 'KB5042578' -ExpectedBranch 'CumulativeUpdate' -Result $result
            $result.PreviousVersion | Should-Be ([System.Version] '16.0.4135.4')
            (Update-SqlDscServerPatchLevel @parameters).Status | Should-Be 'AlreadyInstalled'
        }
    }

    Context 'When the instance has no CU' -Skip:($env:SQLSERVICING_SCENARIO -ne 'Gdr') {
        It 'Should stay on the GDR branch with a higher CU in the same folder' {
            & $verifyUpdate -ExpectedVersion '16.0.1000.6' -ExpectedBranch 'Rtm'

            foreach ($number in @('KB5038325', 'KB5042211'))
            {
                $file = & $saveFixture -KB $number
                Copy-Item -LiteralPath $file.FullName -Destination $parameters.Path -ErrorAction 'Stop'
            }

            $result = Update-SqlDscServerPatchLevel @parameters
            & $verifyUpdate -ExpectedVersion '16.0.1125.1' -ExpectedKB 'KB5042211' -ExpectedBranch 'Gdr' -Result $result
            $result.PreviousVersion | Should-Be ([System.Version] '16.0.1000.6')
            (Update-SqlDscServerPatchLevel @parameters -ServicingPolicy 'Gdr').Status | Should-Be 'AlreadyInstalled'
        }
    }
}
