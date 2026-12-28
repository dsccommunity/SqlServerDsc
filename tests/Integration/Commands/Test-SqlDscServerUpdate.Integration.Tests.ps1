[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscServerUpdate' -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SUITE -ne 'CommandsCu') {
    It 'Should detect a new approved CU without changing the engine' {
        $parameters = @{
            InstanceName = $env:SQLSERVICING_INSTANCE
            Path         = $TestDrive
            ErrorAction  = 'Stop'
        }

        Test-SqlDscServerUpdate @parameters | Should-BeTrue

        $file = & "$PSScriptRoot/Scripts/Save-CISqlServerUpdatePackage.ps1" -KB 'KB5038325'
        Copy-Item -LiteralPath $file.FullName -Destination $TestDrive -ErrorAction 'Stop'

        Test-SqlDscServerUpdate @parameters -MaximumVersion '16.0.4135.3' | Should-BeTrue
        Test-SqlDscServerUpdate @parameters -MinimumVersion '16.0.4003.1' | Should-BeFalse
        Test-SqlDscServerUpdate @parameters -Package $file.Name | Should-BeFalse

        $assessment = Test-SqlDscServerUpdate @parameters -Detailed
        $assessment.Build.Version | Should-Be ([System.Version] '16.0.4003.1')
        $assessment.TargetVersion | Should-Be ([System.Version] '16.0.4135.4')
        $assessment.ReasonCode | Should-Be 'InstalledVersion'

        $observed = Get-SqlDscDatabaseEngineBuild -InstanceName $parameters.InstanceName -ErrorAction 'Stop'
        $observed.Version | Should-Be ([System.Version] '16.0.4003.1')
    }
}
