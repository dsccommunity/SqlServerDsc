# Parameter set tests for both PowerShell editions

## Choose the test cases

Check `(Get-Command -Name 'Get-ExampleEndpoint').ParameterSets.Name` for
the command under test. Use the same set names in both **-ForEach** arrays.

- If the command has no named sets, use one entry with
  `MockParameterSetName = '__AllParameterSets'`.
- If the command has one named set, use one entry with that name.
- If the command has multiple named sets, use one entry per set. Include
  shared parameters in each applicable expectation. For example, **Port**
  belongs to both `ByName` and `ById` below.

## Test multiple named sets

In this example, **Port** has type `System.UInt16`. For the same command,
`Get-Command` displays `<ushort>` in _PowerShell_ 7 and `<uint16>` in
_Windows PowerShell_ 5.1. Compare each parameter set's `ToString()` result
directly with the literal string for that edition.

Replace `Get-ExampleEndpoint` in `Describe` and `BeforeAll` with the
command under test. _Pester_ reads the `Describe` name during discovery.
Both `It` blocks use `$mockCommandName` from `BeforeAll` during the run.

Use **-Skip** to run each block only on its edition.

<!-- markdownlint-disable MD013 -->
```powershell
Describe 'Get-ExampleEndpoint' {
    BeforeAll {
        $mockCommandName = 'Get-ExampleEndpoint'
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockParameterSetName   = 'ByName'
            MockExpectedParameters = '-Name <string> [-Port <ushort>] [<CommonParameters>]'
        }
        @{
            MockParameterSetName   = 'ById'
            MockExpectedParameters = '-Id <int> [-Port <ushort>] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $mockCommandName).ParameterSets |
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
            MockParameterSetName   = 'ByName'
            MockExpectedParameters = '-Name <string> [-Port <uint16>] [<CommonParameters>]'
        }
        @{
            MockParameterSetName   = 'ById'
            MockExpectedParameters = '-Id <int> [-Port <uint16>] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $mockCommandName).ParameterSets |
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
