# Integration tests for _SqlServerDsc_

## Shared discovery setup

_Pester_ loads `Pester.BeforeContainer.ps1` before it discovers each test
file in this directory and its subdirectories. This also applies when CI
selects individual files.

Put dependency setup and checks that all integration tests need in the
shared script.

## Command test setup

During the Run phase, _Pester_ runs the `BeforeAll` block in
[`Commands/Pester.BeforeContainer.ps1`](Commands/Pester.BeforeContainer.ps1)
once for each selected command test file. It sets `$script:moduleName` and
imports _SqlServerDsc_ before the file's own `BeforeAll` block.

## CI selection

Add the test file to the appropriate job in `azure-pipelines.yml`
after its prerequisites. Check that the job selects the test's tags.
