# Command attribute tests

Add the applicable `It` blocks to the command's `Describe`. Use the expected
values from the command's requirements. Read the actual attributes with
`Get-Command`. Keep tests of command behavior separate.

## ConfirmImpact

Check the confirmation level once for a command that supports
`ShouldProcess`. The [parameter set tests](parameter-sets.md) already cover
the presence of **WhatIf** and **Confirm**.

<!-- markdownlint-disable MD013 -->
```powershell
It 'Should have ConfirmImpact set to High' {
    $mockCmdletBinding = (Get-Command -Name 'Set-ExampleEndpoint').ScriptBlock.Attributes |
        Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

    $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
}
```
<!-- markdownlint-enable MD013 -->

## ValidateSet

Use one case per parameter with a fixed list of allowed values. Compare
the complete list in any order. `ValidValues` contains strings, including
for numeric parameters.

<!-- markdownlint-disable MD013 -->
```powershell
It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
    @{
        MockCommandName    = 'Set-ExampleEndpoint'
        MockParameterName  = 'Protocol'
        MockExpectedValues = @('Http', 'Https')
    }
    @{
        MockCommandName    = 'Set-ExampleEndpoint'
        MockParameterName  = 'BufferSize'
        MockExpectedValues = @('512', '1024', '2048')
    }
) {
    $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
        Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

    Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
}
```
<!-- markdownlint-enable MD013 -->

## ValidateRange

Use one case per parameter with explicit bounds. Check both limits on the
attribute. This covers the declaration without testing how _PowerShell_
rejects invalid input.

<!-- markdownlint-disable MD013 -->
```powershell
It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
    @{
        MockCommandName   = 'Set-ExampleEndpoint'
        MockParameterName = 'Port'
        MockMinimum       = 1
        MockMaximum       = 65535
    }
    @{
        MockCommandName   = 'Set-ExampleEndpoint'
        MockParameterName = 'RetryCount'
        MockMinimum       = 0
        MockMaximum       = 5
    }
) {
    $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
        Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

    $mockValidateRange.MinRange | Should-Be $MockMinimum
    $mockValidateRange.MaxRange | Should-Be $MockMaximum
}
```
<!-- markdownlint-enable MD013 -->

## OutputType

Choose one of the following patterns. Check the declared type names,
including the namespace and any array suffix. Test what the command
returns in the relevant behavior tests.

### Types shared by all parameter sets

Check the complete list once when all sets share the same declaration.

<!-- markdownlint-disable MD013 -->
```powershell
It 'Should declare the expected output types' {
    $mockOutputTypes = @((Get-Command -Name 'Set-ExampleEndpoint').OutputType.Name)

    Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Uri') -IgnoreOrder
}
```
<!-- markdownlint-enable MD013 -->

### Types declared per parameter set

Use one case per set when the command specifies **ParameterSetName** on
`OutputType`. Read the attributes to keep each type associated with its
set. The command's `OutputType` list alone loses that association.

<!-- markdownlint-disable MD013 -->
```powershell
It 'Should declare the expected output types for parameter set <MockParameterSetName>' -ForEach @(
    @{
        MockCommandName         = 'Get-ExampleAddress'
        MockParameterSetName    = 'All'
        MockExpectedOutputTypes = @('System.Uri[]')
    }
    @{
        MockCommandName         = 'Get-ExampleAddress'
        MockParameterSetName    = 'ByName'
        MockExpectedOutputTypes = @('System.Uri')
    }
) {
    $mockOutputTypes = @(
        (Get-Command -Name $MockCommandName).ScriptBlock.Attributes |
            Where-Object -FilterScript {
                $_ -is [System.Management.Automation.OutputTypeAttribute] -and
                $_.ParameterSetName -contains $MockParameterSetName
            } |
            ForEach-Object -Process { $_.Type.Name }
    )

    Should-BeCollection -Actual $mockOutputTypes -Expected $MockExpectedOutputTypes -IgnoreOrder
}
```
<!-- markdownlint-enable MD013 -->
