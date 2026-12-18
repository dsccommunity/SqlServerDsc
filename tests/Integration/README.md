# Integration tests for _SqlServerDsc_

## Shared discovery setup

_Pester_ loads `Pester.BeforeContainer.ps1` before it discovers each test
file in this directory and its subdirectories. This also applies when CI
selects individual files.

Put dependency setup and checks that all integration tests need in the
shared script.

## CI selection

Add the test file to the appropriate job in `azure-pipelines.yml`
after its prerequisites. Check that the job selects the test's tags.
