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

## Resource test setup and cleanup

During the Run phase, the `BeforeAll` block in
[`Resources/Pester.BeforeContainer.ps1`](Resources/Pester.BeforeContainer.ps1)
defines two script blocks for tests that use the Local Configuration
Manager (LCM).

DSC v3 tests do not use these script blocks.

## CI selection

Add the test file to the appropriate job in `azure-pipelines.yml`
after its prerequisites. Check that the job selects the test's tags.
