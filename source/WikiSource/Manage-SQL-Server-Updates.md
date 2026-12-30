---
Category: How-to
---

# Manage SQL Server updates

Use _SqlServerUpdate_ to apply approved updates to one installed SQL Server
instance on Windows. Use _SqlServerUpdatePackageFile_ to maintain executables
for one or more instances. You can also use an existing distribution tool to
populate the approved folder.

SQL Server releases cumulative updates (CUs) and General Distribution
Releases (GDRs). Security updates can apply to the GDR branch or the CU
branch. Use the update for your instance's servicing branch.

## Requirements

- The target node must run Windows.
- The target instance must run _SQL Server Database Engine_ 2017 or later.
- Install the _SqlServer_ or _SQLPS_ PowerShell module. Use _SqlServer_ on
  SQL Server 2017.
- Start the Database Engine and verify that the execution account can
  connect to it. Service startup is a separate operation.
- Create the package folder and set its permissions before publishing
  files. Allow only the accounts that approve or publish updates to write
  to it. Give installation accounts read access.

Use standalone instances, including availability group replicas. Schedule
each replica and manage failover separately. For initial installation or a
major version upgrade, use the separate _SqlSetup_ workflow. This guide
covers updates within the current major version on standalone instances.

> [!WARNING]
> Prepare a manual recovery plan before applying an update. SQL Server Setup
> can restart SQL Server services and update shared components on the host.
> Plan for these effects on applications and other instances.
> _SqlServerUpdate_ has no rollback operation.

## Choose the resources

<!-- markdownlint-disable MD013 -->
| Resource | When to use it | What it does |
| --- | --- | --- |
| _SqlServerUpdate_ | Use DSC to patch a running instance. | Checks the approved source and installs one applicable update. |
| _SqlServerUpdatePackageFile_ | Use DSC to maintain the approved file. | Saves or removes one executable. You can use it on a separate distribution node. |
| _Service_ | Use DSC to make sure the Database Engine runs before patching. | Starts an existing Database Engine service when required. |
<!-- markdownlint-enable MD013 -->

## Put an approved package into service

The [combined PowerShell DSC example][combined] downloads one GDR and
applies that package to the default instance of SQL Server 2022. The
package and service blocks can run in either order. The update block uses
**DependsOn** to wait for both.

```text
SqlServerUpdate
├── SqlServerUpdatePackageFile (approved executable)
└── Service (optional running service prerequisite)
```

1. Change **InstanceName** to your local instance. Use `MSSQLSERVER` for
   the default instance. For a named instance such as `Sales`, the service
   name is `MSSQL$Sales`.
1. Replace the historical example KB with the update you approved for this
   major version and servicing branch. Keep **DestinationPath**, **Path**
   and **Package** consistent.
1. Omit the _Service_ block and its **DependsOn** entry if another process
   keeps the Database Engine running.
1. Review the license terms and set **AcceptLicensingTerms** before
   installation. Compile and apply the configuration in your maintenance
   window.
1. Verify the running build and branch, and handle any reboot requirement
   before you apply another update.

Use the [package-only example][save] to maintain one file on a distribution
node. Use the [standalone update example][share] to patch an instance from
a share that another process populates. For a target node without internet
access, prepare the files on a connected computer and copy them to the
approved folder or share.

To search an offline copy of the [Microsoft builds workbook][workbook]
without Excel, supply **BuildReferencePath** to
`Find-SqlDscServerUpdatePackage`. Some SQL Server 2017 and 2019 packages
have ambiguous servicing information in the executable. Keep an
approved copy of the workbook with those files. Supply its local path
as **BuildReferencePath** when you check or apply an update. Selection
stops if it cannot establish the servicing branch.

### Set access for each operation

The account that checks the instance must be able to read local SQL Server
registration, check the service and connect to the running instance. To
install an update, use an account that can run SQL Server Setup elevated.
That account must also be able to write to its temporary directory.

For package publishing, grant the distribution account permission to read,
create, rename and delete files and create temporary directories in the
approved folder. Grant access at both the share and file system where
applicable. To download by KB, allow access to Microsoft's builds workbook,
Update Catalog and download locations. Use an official Microsoft package
URL when you supply **Url**. Keep the original executable name, including
the KB number, in the URL or **DestinationPath**. This lets the file resource
check the selected release offline, even if a mirror renames the download.

The save and removal commands create a temporary lock file beside the
package. For example, `CU1.exe` uses `CU1.exe.lock`. The account that removes
packages must also be able to create and delete the lock file. If another
operation holds the lock, wait for it to finish and try again. Other
distribution tools must also respect this lock or run at a different time.

The execution identity accesses a share by default. Supply
**SourceCredential** for a separate account. Give that account only the
share and file access it needs. It does not run Setup. For PowerShell DSC,
use **PsDscRunAsCredential** if an operation must run under a different
execution identity. Protect credentials in the compiled configuration as
described in [Securing the MOF file][mof].

### Verify the source

The package commands and resources use the Microsoft signature to verify
updates. Setup runs from a verified local copy. Prepare certificate trust
on offline nodes so that Windows can validate the signature.

If a KB has several catalog files, specify **Url** to select one.
During online verification, the package commands use only the Microsoft
SHA-256 checksum for that exact URL. A mismatch prevents publication.
If the catalog has no checksum for the selected URL, for example a mirror,
the commands warn and still require a valid Microsoft signature.
Use `Test-SqlDscServerUpdatePackage` to verify an executable after inspection.

## Choose the servicing policy

<!-- markdownlint-disable MD013 -->
| **ServicingPolicy** | Result |
| --- | --- |
| `CurrentBranch` | Keeps the current servicing branch. On an unpatched RTM build, selects GDR updates. |
| `Gdr` | Selects GDR-only updates. Reports a conflict if the instance already uses the CU branch. |
| `CumulativeUpdate` | Selects CUs and applicable CU-branch security updates. Permits a move to CU servicing through a CU. |
<!-- markdownlint-enable MD013 -->

> [!IMPORTANT]
> A CU-branch security update requires an installed CU. A larger build
> number on one branch cannot show that it has a security fix from the
> other branch. Check the release notes for the update that applies to
> your instance. See [Microsoft's servicing guidance][branches].

Set **Path** to browse the approved folder on each check. DSC selects the
highest applicable build. Adding a package can therefore trigger a patch
on the next enforcement. Set **MaximumVersion** to hold back builds under
review and **MinimumVersion** to enforce a baseline. Both limits are
optional and inclusive. Changing the maximum cannot downgrade an instance.
A newer installed build on the permitted branch is compliant and generates
a warning.

To select one executable, set **Path** and **Package** and omit the version
limits. To audit a minimum without any source, omit **Path** and **Package**.
If the instance needs an update and no package can meet the minimum, add
an applicable package before enforcing. An inaccessible folder stops the
check. An empty folder can be valid if the instance meets the policy.

Inspect **Reasons** on either resource to see why it needs a change.
For example, *SqlServerUpdate* reports the installed and approved builds
when a newer package applies. *SqlServerUpdatePackageFile* explains
whether the file is missing, failed verification or has a different KB.
An empty array means the configured policy is satisfied.

## Inspect and patch from PowerShell

<!-- markdownlint-disable MD013 -->
| Command | What it does |
| --- | --- |
| `Find-SqlDscServerUpdatePackage` | Lists update descriptions from Microsoft online with **Online**, from a local workbook or from a package folder. |
| `Get-SqlDscServerUpdatePackage` | Reads the build, update type and KB from one executable. |
| `Test-SqlDscServerUpdatePackage` | Checks one file's identity and signature. Returns a Boolean value. |
| `Save-SqlDscServerUpdatePackage` | Downloads and verifies a package by KB or URL. Returns the saved file. |
| `Remove-SqlDscServerUpdatePackageFile` | Removes one verified update executable. |
| `Get-SqlDscDatabaseEngineBuild` | Reports the installed build, update level, KB and servicing branch when available. |
| `Assert-SqlDscDatabaseEngineBuild` | Stops the pipeline if the running version, KB or servicing branch differs from the values you specify. |
| `Install-SqlDscServerUpdatePackage` | Applies one executable to one local instance and returns the installation result. |
| `Test-SqlDscServerUpdate` | Returns a Boolean by default. Use **Detailed** for the observed build, target version and reason for a change. |
| `Update-SqlDscServerPatchLevel` | Selects the highest applicable approved build, applies one package if required and returns the result. |
<!-- markdownlint-enable MD013 -->

For example, read the current build and check a GDR baseline without a
package source. Replace the example version with your approved minimum.

```powershell
Get-SqlDscDatabaseEngineBuild -InstanceName 'Sales'
$policy = @{
    InstanceName    = 'Sales'
    ServicingPolicy = 'Gdr'
    MinimumVersion  = '16.0.1125.1'
}
Test-SqlDscServerUpdate @policy
Test-SqlDscServerUpdate @policy -Detailed
```

Use **WhatIf** to preview a command that changes state. Require explicit
license acceptance before installation. If you call the direct installer
to move an RTM or GDR instance to the CU branch, use **AllowCumulativeUpdate**.

## Check the result and handle a reboot

The installer waits for Setup to exit without a time limit. If an external
tool interrupts the installer, confirm that Setup has stopped before you
retry or remove staged files. A cleanup warning identifies the temporary
directory. Follow the reboot instructions even if cleanup failed.

Read **PreviousVersion**, **TargetVersion**, **InstalledVersion**, **Status**,
**ExitCode**, **RebootRequired** and **LogPath** when available. If Windows
already needs a reboot, the commands warn and return `SkippedPendingReboot`.
For an instance that needs a patch, the resource reports drift and
enforcement fails. Reboot Windows through your maintenance process and
retry.

Exit code `3010` means Setup completed and requires a Windows reboot.
The resource requests an LCM reboot by default for this outcome. The
[LCM reboot settings][lcm] control how it proceeds. For external
orchestration or a CI agent, set **SuppressReboot** to suppress this request
and handle the reboot yourself. SQL Server service restarts can still occur.
If Setup reports that it initiated a reboot, stop the sequence.

After Setup exits and you complete any required reboot, verify the running
build before you apply another patch. For example, check that the Sales
instance runs the approved CU14 build.

```powershell
$expected = @{
    InstanceName            = 'Sales'
    ExpectedVersion         = '16.0.4135.4'
    ExpectedKB              = 'KB5038325'
    ExpectedServicingBranch = 'CumulativeUpdate'
}
Assert-SqlDscDatabaseEngineBuild @expected
```

Omit **ExpectedKB** and **ExpectedServicingBranch** to check only the
version. The command returns no output on success. A stopped instance or
any other version, including a newer build, causes a terminating error.
If Setup fails or the build differs from the target, inspect the
[Setup logs][logs].

## Export a baseline or package list with DSC v3

Supply a local instance filter to read the observed build as a minimum, or
a directory filter to list the update packages in one folder.

<!-- markdownlint-disable MD013 -->
```powershell
'{"InstanceName":"Sales"}' | dsc resource export --resource SqlServerDsc/SqlServerUpdate --file -
'{"Path":"C:/Approved"}' | dsc resource export --resource SqlServerDsc/SqlServerUpdatePackageFile --file -
```
<!-- markdownlint-enable MD013 -->

The instance export captures a baseline and the detected servicing policy.
Review the policy and add the approved source and license acceptance before
you use the export to patch a node. Package export requires a directory
filter. Supply any required credentials again before applying an export.

## Withdraw a package

Update all configurations that require the file before you remove it. Select
a replacement if those instances still need a patch. Use the [withdraw
example][remove] to set **_exist** to `$false` for one **DestinationPath**.
This keeps other files and installed updates in place. To stop managing an
instance's patch level, remove its _SqlServerUpdate_ block and apply the
updated configuration. Use your manual recovery plan if an installed patch
must be removed.

<!-- markdownlint-disable MD013 -->
[combined]: https://github.com/dsccommunity/SqlServerDsc/blob/main/source/Examples/Resources/SqlServerUpdate/1-InstallApprovedUpdate.ps1
[share]: https://github.com/dsccommunity/SqlServerDsc/blob/main/source/Examples/Resources/SqlServerUpdate/2-UseApprovedUpdatesFromShare.ps1
[save]: https://github.com/dsccommunity/SqlServerDsc/blob/main/source/Examples/Resources/SqlServerUpdatePackageFile/1-SaveApprovedUpdate.ps1
[remove]: https://github.com/dsccommunity/SqlServerDsc/blob/main/source/Examples/Resources/SqlServerUpdatePackageFile/2-WithdrawApprovedUpdate.ps1
[workbook]: https://aka.ms/sqlserverbuilds
[mof]: https://learn.microsoft.com/en-us/powershell/dsc/pull-server/securemof?view=dsc-1.1
[branches]: https://learn.microsoft.com/en-us/troubleshoot/sql/releases/new-mu-servicing-model
[lcm]: https://learn.microsoft.com/en-us/powershell/dsc/configurations/reboot-a-node?view=dsc-1.1
[logs]: https://learn.microsoft.com/en-us/sql/database-engine/install-windows/view-and-read-sql-server-setup-log-files
<!-- markdownlint-enable MD013 -->
