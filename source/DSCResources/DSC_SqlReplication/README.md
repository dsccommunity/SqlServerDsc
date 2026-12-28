# Description

The `SqlReplication` DSC resource manages SQL Replication distribution
and publishing.

## Requirements

* Target machine must be running Windows Server 2012 or later.
* Target machine must be running SQL Server 2012 or later.
* When using the resource against an SQL Server 2022 instance, the module
  _SqlServer_ v22.0.49-preview or newer must be installed.

## SQL Agent readiness

When configuring a new local distributor, the resource waits for SQL Agent on
that instance before making changes. When configuring a remote distributor,
it checks both the publisher and distributor before registering the publisher.
Already configured instances and removal do not require this wait.

Each instance has a 120-second polling budget. Readiness requires a running
Agent service, enabled Agent XPs, and a clear Agent startup flag. The resource
checks the service state and XP availability before it calls the startup check.
If Agent XPs stays disabled, the wait times out and reports that state.
The resource does not start the service or enable Agent XPs. Configure these
prerequisites before you apply the replication configuration.
SQL inspection runs through the existing replication connection under the resource
execution identity. No separate SQL Agent credential is required.

The identity must be able to read the Agent XPs setting in
`master.sys.configurations`, inspect `master.sys.dm_server_services`, and execute
`master.dbo.xp_sqlagent_is_starting`. The startup procedure is undocumented;
missing procedures, permission errors and invalid results fail explicitly.
The resource does not grant permissions or retry replication changes.

Query timeouts are capped at five seconds, rounded to whole seconds, and the
original connection statement timeout is restored afterward. The polling deadline
cannot cancel an in-flight query or connection attempt. A timeout identifies the
instance and last observed Agent state.

## Known issues

### SQLPS cannot configure replication on SQL Server 2022 and 2025

On the tested installations of _SQL Server 2022_ and _SQL Server 2025_,
the bundled _SQLPS_ module loads a different version of
`Microsoft.SqlServer.ConnectionInfo` from the version that Replication
Management Objects (RMO) requires. The Local Configuration Manager can
fail to read, test or apply the replication configuration. The error
identifies the assembly that it cannot load.

| SQL Server | Version that SQLPS loads | Version that RMO requires |
| --- | --- | --- |
| 2022 | `16.0.0.0` | `16.200.0.0` |
| 2025 | `17.0.0.0` | `17.100.0.0` |

Install the _SqlServer_ PowerShell module on the target node and make
sure the Local Configuration Manager uses it. The integration tests use
_SqlServer_ `22.0.59` for _SQL Server 2022_ and `22.4.5.1` for
_SQL Server 2025_. Loading the matching `ConnectionInfo` file from the
SQL Server installation directory alone does not resolve all client
dependencies.

The _SQLPS_ integration jobs skip the distributor and publisher tests
on these two versions if the assemblies do not match. The _SqlServer_
jobs continue to test these configurations. See the
[compatibility results][sqlps-results] for details.

[sqlps-results]: https://github.com/dsccommunity/SqlServerDsc/issues/2610#issuecomment-8126307895

All issues are not listed here, see [here for all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlReplication).
