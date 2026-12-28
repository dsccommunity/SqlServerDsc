# Parameter set tests for both PowerShell editions

## Choose the test cases

Check `(Get-Command -Name 'Get-ExampleEndpoint').ParameterSets.Name` for
the command under test. Use the same set names in each **-ForEach** array.

- If the command has no named sets, use one entry with
  `MockParameterSetName = '__AllParameterSets'`.
- If the command has one named set, use one entry with that name.
- If the command has multiple named sets, use one entry per set. Include
  shared parameters in each applicable expectation. For example, **Port**
  belongs to both `ByName` and `ById` below.

## Check the set count and syntax

Check the expected number of sets once per command. The syntax cases
look up each expected set by name, so they can miss an extra set. Count
`__AllParameterSets` as one set for a command without named sets.

Use one `It` block without **-Skip** when the expected syntax is the same
on both _PowerShell_ editions. When the syntax differs, use a separate
`It` block for each edition. Keep the default set and pipeline tests
outside the edition-specific blocks so they run once on each edition.

In this example, **Port** has type `System.UInt16`. For the same command,
`Get-Command` displays `<ushort>` in _PowerShell_ 7 and `<uint16>` in
_Windows PowerShell_ 5.1. Compare each parameter set's `ToString()` result
directly with the literal string for that edition.

Replace `Get-ExampleEndpoint` in `Describe` and each `MockCommandName` entry
with the command under test. Keep the command name, set name, and expected
parameters together in each **-ForEach** hashtable. _Pester_ supplies
`$MockCommandName` to that case. In other tests, specify the command name
directly where you use it.

Use **-Skip** to run each block only on its edition.

<!-- markdownlint-disable MD013 -->
```powershell
Describe 'Get-ExampleEndpoint' {
    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Get-ExampleEndpoint').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Get-ExampleEndpoint'
            MockParameterSetName   = 'ByName'
            MockExpectedParameters = '-Name <string> [-Port <ushort>] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Get-ExampleEndpoint'
            MockParameterSetName   = 'ById'
            MockExpectedParameters = '-Id <int> [-Port <ushort>] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on Windows PowerShell' -Skip:($PSEdition -ne 'Desktop') -ForEach @(
        @{
            MockCommandName        = 'Get-ExampleEndpoint'
            MockParameterSetName   = 'ByName'
            MockExpectedParameters = '-Name <string> [-Port <uint16>] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Get-ExampleEndpoint'
            MockParameterSetName   = 'ById'
            MockExpectedParameters = '-Id <int> [-Port <uint16>] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }
}
```
<!-- markdownlint-enable MD013 -->

On each edition, check that the cases for that edition pass and that
_Pester_ skips the matching cases for the other edition.

## Check the default parameter set once per command

If the command declares a default parameter set, add this `It` block to
the same `Describe`. Replace the command name and `ByName` with the expected
values. The default applies to the whole command.

<!-- markdownlint-disable MD013 -->
```powershell
It 'Should use ByName as the default parameter set' {
    (Get-Command -Name 'Get-ExampleEndpoint').DefaultParameterSet | Should-Be 'ByName'
}
```
<!-- markdownlint-enable MD013 -->

## Check pipeline input by value for each parameter set

If the command accepts pipeline input by value, add this `It` block to
the same `Describe`. Include one case per set. List all parameters that
accept input by value in `MockExpectedPipelineParameters`. Use `@()` for
a set that accepts none.

Read `ValueFromPipeline` from the selected set. Comparing the complete
list catches missing and unexpected pipeline parameters. The order of
the names does not matter. `ValueFromPipelineByPropertyName` is a separate
setting.

<!-- markdownlint-disable MD013 -->
```powershell
It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
    @{
        MockCommandName                = 'Get-ExampleEndpoint'
        MockParameterSetName           = 'ByName'
        MockExpectedPipelineParameters = @('Name')
    }
    @{
        MockCommandName                = 'Get-ExampleEndpoint'
        MockParameterSetName           = 'ById'
        MockExpectedPipelineParameters = @('Id')
    }
) {
    $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
        Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

    $mockPipelineParameters = @(
        $mockParameterSet.Parameters |
            Where-Object -FilterScript { $_.ValueFromPipeline } |
            Select-Object -ExpandProperty Name
    )

    Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
}
```
<!-- markdownlint-enable MD013 -->
