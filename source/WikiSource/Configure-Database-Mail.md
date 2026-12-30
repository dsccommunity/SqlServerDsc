---
Category: How-to
---

# Configure Database Mail

To send email from _SQL Server_, enable _Database Mail_ and link at least one
account to a profile. The account specifies the sender and the outgoing mail
server (SMTP server). The profile tells _SQL Server_ which accounts to use.

If you already use _SqlDatabaseMail_, read the
[migration steps](#migrate-from-sqldatabasemail) before you make changes.

## Choose the resources

> [!TIP]
> To enable _Database Mail_, use _SqlConfiguration_ with **OptionName** set to
> `Database Mail XPs` and **OptionValue** set to `1`.
> _SqlDatabaseMailConfiguration_ controls only the logging level.

The table shows what you need for a new setup. You can reuse an existing
account or profile. To do this, specify its name in
_SqlDatabaseMailProfileAccount_. You only need a separate block for that
account or profile if you want DSC to manage its settings.

<!-- markdownlint-disable MD013 -->
| Resource | Required for a new setup? | What it does |
| --- | --- | --- |
| _SqlConfiguration_ | Yes, if mail is disabled | Enables _Database Mail_ on the instance. |
| _SqlDatabaseMailConfiguration_ | No | Sets the logging level for all profiles on the instance. |
| _SqlDatabaseMailAccount_ | Yes | Sets the sender address, SMTP server and authentication method. |
| _SqlDatabaseMailProfile_ | Yes | Creates a profile and controls public access to it. |
| _SqlDatabaseMailProfileAccount_ | Yes | Links one account to one profile and sets its place in the sending order. |
| _SqlAgentMail_ | No | Selects the profile for _SQL Server Agent_ notifications. |
<!-- markdownlint-enable MD013 -->

## Set the resource order

The [complete PowerShell DSC example][example] uses **DependsOn** to enable
_Database Mail_ first. DSC can then create the `Alerts` account and the
`Operations` profile in either order. Both must exist before DSC can link them.

```text
SqlConfiguration (enable Database Mail XPs)
    ├── SqlDatabaseMailConfiguration (optional)
    ├── SqlDatabaseMailAccount ──┐
    └── SqlDatabaseMailProfile ──┤
                                 ↓
                    SqlDatabaseMailProfileAccount
                                 ↓
                    SqlAgentMail (optional)
```

The example configures logging independently. It selects the profile for
_SQL Server Agent_ only after DSC links the account to the profile.
If you omit a block, remove references to that block from **DependsOn**.

To use more than one account, add a link for each account in the profile.
Set **SequenceNumber** on each link. _Database Mail_ tries the account with
the lowest number first.

## Adapt the example

1. Replace `MSSQLSERVER` with your instance name if you use a named instance.
1. In _SqlDatabaseMailAccount_, set **EmailAddress**, **MailServerName** and
   **TcpPort** to match your mail service. The example uses port `587` and
   sets **EnableSsl** to `$true` to encrypt the connection.
1. Set **Authentication** to match your SMTP server. The example uses `Basic`.
   Supply **SmtpCredential** when you compile the configuration. Use a
   certificate to protect the credential in the compiled MOF file. For
   `Windows` or `Anonymous`, remove the **SmtpCredential** property and the
   `$SmtpCredential` parameter from the example.
1. Check **PublicAccess** before you apply the configuration. The example sets
   it to `Default`, which replaces the current public default profile. Use
   `Public` for a public profile that is not the default. Use `Private` to
   remove public access. Users still need permission to send mail.
1. Compile and apply the configuration. Then
   [check that mail works](#check-that-mail-works).

## Migrate from SqlDatabaseMail

The MOF-based _SqlDatabaseMail_ resource is deprecated and will be removed
in a future release. The class-based resources let you manage the account,
profile and link separately.

> [!WARNING]
> Do not set **Ensure** to `Absent` in the old _SqlDatabaseMail_ block during
> migration. If you apply that configuration, DSC can delete the account and
> profile.

Replace the old block with the resources you need. Keep **ServerName** and
**InstanceName** the same in each block. Use the existing **AccountName** and
**ProfileName** for the account, profile and link. Copy **EmailAddress**,
**MailServerName** and **TcpPort** to _SqlDatabaseMailAccount_.

### Check the settings that can change

The old resource checked whether `Database Mail XPs` was enabled before it
created or updated an account. The new mail resources do not check this
option. Keep the _SqlConfiguration_ block if you already have one. Otherwise,
check that `Database Mail XPs` is `1` or add the block from the example.

When you created an account with the old resource, **DisplayName** and
**ReplyToAddress** each defaulted to **EmailAddress**. To keep that behavior,
set both properties to the sender address in _SqlDatabaseMailAccount_.
If you omit either property, DSC uses the _SQL Server_ default for a new
account and keeps the current value for an existing account.

<!-- markdownlint-disable MD013 -->
| Setting | What the old resource did | How to keep the same behavior |
| --- | --- | --- |
| SMTP authentication | With **UseDefaultCredentials** set to `$true`, it used the _Database Engine_ service account. | Set **Authentication** to `Windows` for that account. If you used anonymous access, select `Anonymous`. |
| Description | It used one **Description** for both the new account and the new profile. | Copy **Description** to both resource blocks if you want the same text. |
| Profile access | It made a new profile the public default. | Set **PublicAccess** to `Default` to select that profile. If you omit it, DSC creates a private profile or keeps the existing access. |
| Account order | It linked the account to a new profile at position `0`. | Set **SequenceNumber** to `0` to reproduce that order. If you omit it, DSC uses `1` for a new link and keeps the position of an existing link. |
| Logging | **LoggingLevel** applied to the entire instance. | Set **LoggingLevel** once in _SqlDatabaseMailConfiguration_, even if you have several profiles. |
| Agent notifications | It selected the profile for _SQL Server Agent_. | Set **ProfileName** in _SqlAgentMail_. _SQL Server Agent_ can use only one profile at a time. |
<!-- markdownlint-enable MD013 -->

Update each **DependsOn** reference to the old block. For example, if a step
needs a profile with an account, make it depend on
_SqlDatabaseMailProfileAccount_. Recompile and apply the configuration.

## Export the current settings with DSC v3

Use `dsc resource export` with any of the five mail resources. Each command
exports one resource type. For example, list the profiles on all local
Database Engine instances that the target node has registered.

```powershell
dsc resource export --resource SqlServerDsc/SqlDatabaseMailProfile
```

To select one instance, supply **InstanceName**. Include it when you specify
a remote **ServerName** or a **Port**. DSC uses **Protocol** and **Port**
to connect to SQL Server and leaves both empty in the export. The SMTP
port (**TcpPort**) is part of the exported mail account settings.

This example lists the accounts linked to the `Operations` profile on the
`Finance` instance.

```powershell
$filter = @{
    instanceName = 'Finance'
    profileName  = 'Operations'
} | ConvertTo-Json -Compress

$type = 'SqlServerDsc/SqlDatabaseMailProfileAccount'
$filter | dsc resource export --resource $type --file -
```

<!-- markdownlint-disable MD013 -->
| Resource | What the export includes | Optional filters within an instance |
| --- | --- | --- |
| _SqlDatabaseMailConfiguration_ | The logging level | None |
| _SqlDatabaseMailAccount_ | Senders and SMTP settings | **AccountName** |
| _SqlDatabaseMailProfile_ | Profiles and public access | **ProfileName** |
| _SqlDatabaseMailProfileAccount_ | Links and sequence numbers | **ProfileName**, **AccountName** or both |
| _SqlAgentMail_ | The active Database Mail profile, if any | **ProfileName** |
<!-- markdownlint-enable MD013 -->

Omit a key to match all its values. A blank key stops the export. Supply
only connection settings and the filters in the table. For example,
**LoggingLevel** and **EnableSsl** are settings that the export reads.
You cannot use them to select objects. Each exported object that has
**_exist** sets it to `$true`. The export rejects `_exist = $false`.

> [!IMPORTANT]
> Export never returns credentials, sign-in names or passwords.
> **Credential**, **SmtpCredential** and **SmtpUserName** stay empty.
> **AccountName** identifies a Database Mail account. It is separate from
> the SMTP sign-in name. Before you apply an export, remove empty optional
> properties and read-only properties such as **Reasons** and **SmtpUserName**.
> Supply the SQL Server credential if needed. For `Basic` authentication,
> supply **SmtpCredential**.

The process that runs the export needs read access to each selected instance.
If a read fails, the export stops. Select one instance to limit the scope.

> [!NOTE]
> If no objects match, the resource returns an empty list. The PowerShell
> adapter in DSC 3.3.0 and 3.4.0-preview.5 can report an error for an empty
> list. Use the corresponding `Get-SqlDsc*` command to check for matches.

## Check that mail works

> [!IMPORTANT]
> Restart _SQL Server Agent_ after you change its mail profile.
> _SqlAgentMail_ does not restart the service for you.

Send a test message through the profile and check that it arrives. DSC can
check the SMTP user name for `Basic` authentication, but it cannot check the
stored password. If only the password changes, pipe the account from
`Get-SqlDscMailAccount` to `Set-SqlDscMailServer`. Set **Authentication** to
`Basic` and supply the new **SmtpCredential**.

## Remove a mail configuration

To remove only one account from a profile, set **_exist** to `$false` on
the matching _SqlDatabaseMailProfileAccount_ block. This keeps both the
account and the profile.

To remove the entire setup, use **DependsOn** to reverse the creation order.

1. If _SQL Server Agent_ uses the profile, select another profile or set
   **_exist** to `$false` in _SqlAgentMail_. Restart the service after the
   change.
1. Set **_exist** to `$false` on each link that you want to remove.
1. Set **_exist** to `$false` on the profiles and accounts you no longer need.
   DSC refuses to delete a profile or account that still has links.
1. If nothing else on the instance uses _Database Mail_, you can disable it.
   In _SqlConfiguration_, set **OptionName** to `Database Mail XPs` and
   **OptionValue** to `0`.

<!-- markdownlint-disable MD013 -->
[example]: https://github.com/dsccommunity/SqlServerDsc/blob/main/source/Examples/Resources/SqlDatabaseMailAccount/2-ConfigureDatabaseMail.ps1
<!-- markdownlint-enable MD013 -->
