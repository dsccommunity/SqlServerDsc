# Remove-CISqlServerFromImage

## Overview

This function removes pre-installed SQL Server components from Microsoft
Hosted CI agents that may conflict with SQL Server Sysprep/PrepareImage
operations.

## Problem Statement

Microsoft Hosted agents (both `windows-2022` and `windows-2025` images) come
with pre-installed SQL Server components such as:

- SQL Server LocalDB
- SQL Server Client Tools
- SQL Server Shared Components
- SQL Server ODBC Drivers
- SQL Server OLE DB Providers
- SQL Server Native Client

These pre-installed components are incompatible with SQL Server
PrepareImage/Sysprep operations, causing setup to fail with the error:

> Setup has detected that there are SQL Server features already installed on
> this machine that do not support Sysprep.

## Solution

This function identifies and removes SQL Server-related products from the
system registry before running PrepareImage operations. It:

1. Scans the Windows registry for SQL Server-related products
1. Identifies uninstall methods (MSI or custom uninstaller)
1. Removes each product silently
1. Provides detailed logging of the removal process

## CI usage

Azure Pipelines calls the function on a disposable Windows agent before
the PrepareImage tests. The function checks for a Windows Azure Pipelines
agent before it reads the registry. It removes components without prompting.

```yaml
- powershell: |
    Import-Module -Name ./tests/TestHelpers/CommonTestHelper.psm1
    Remove-CISqlServerFromImage -Verbose
  name: removeSqlServerComponents
  displayName: 'Remove pre-installed SQL Server components'
```

## How It Works

1. **Registry Scan**: Searches both 32-bit and 64-bit registry uninstall
   locations
1. **Pattern Matching**: Uses multiple patterns to identify SQL Server-related
   products
1. **Uninstall Method Detection**: Automatically detects whether to use:
   - `msiexec.exe` for MSI-based products
   - Custom uninstaller for EXE-based products
1. **Silent Uninstall**: Runs all uninstallers with quiet/silent flags to avoid
   prompts
1. **Logging**: Creates detailed logs in `%TEMP%` for troubleshooting

## Results

The function reports the number of removed, failed and skipped components.
Check the warnings for each failed removal.

## Products Removed

The function removes products matching these patterns.

- `*SQL Server*LocalDB*`
- `*SQL Server*Client*`
- `*SQL Server*Shared*`
- `*SQL Server*Browser*`
- `*SQL Server*Management*`
- `*SQL Server*Tools*`
- `*SQL Server*Native*Client*`
- `*SQL Server*ODBC*`
- `*SQL Server*OLE*DB*`
- `*SQL Server*T-SQL*`
- `*SQL Server*Command*Line*Utilities*`
- `*SQL Server*Data*Tier*`
- `*Microsoft*ODBC*Driver*SQL*Server*`
- `*Microsoft*OLE*DB*Driver*SQL*Server*`

## Safety

- Validates uninstall methods before execution
- Logs all actions for audit trail
- Handles errors gracefully without stopping the entire process

## Notes

- A system restart may be required after removal for changes to take full effect
- Run the function before the tests install SQL Server instances.

## Related Issues

- [Issue #2212](https://github.com/dsccommunity/SqlServerDsc/issues/2212):
  PrepareImage support and CI integration
