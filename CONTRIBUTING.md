# Contributing to SqlServerDsc

If you are keen to make SqlServerDsc better, why not consider contributing your work
to the project? Every little change helps us make a better resource for everyone
to use, and we would love to have contributions from the community.

## Core contribution guidelines

Please check out common DSC Community [contributing guidelines](https://dsccommunity.org/guidelines/contributing).

## Documentation with Markdown

In each resource folder there is a README.md that is the main resource
documentation, parameter descriptions are documented in the resource schema
MOF file. And examples are added to the resource examples folder.

On build the resources README, schema.mof and example files will be parsed
and build a wiki page and conceptual help for each resource.

The parameter descriptions in the schema MOF file can contain markdown
code. That markdown code will only be used in the Wiki page and will be
automatically removed in the conceptual help.

The following table is a guideline on when to use markdown code in parameter
description. There can be other usages that are not described here. Backslash
must always be escaped (using `\`, e.g `\\`).

<!-- markdownlint-disable MD013 - Line length -->
Type | Markdown syntax | Example
-- | -- | --
**Parameter reference** | `**ParameterName**` (bold) | **ParameterName**
**Parameter value reference** | `` `'String1'` ``, `` `$true` ``, `` `50` `` (inline code-block) | `'String1'`, `$true`, `50`
**Name reference** (resource, modules, products, or features, etc.) | `_Microsoft SQL Server Database Engine_` (Italic) | _Microsoft SQL Server Database Engine_
**Path reference** | `` `C:\\Program Files\\SSRS` `` | `C:\\Program Files\\SSRS`
**Filename reference** | `` `log.txt` `` | `log.txt`

<!-- markdownlint-enable MD013 - Line length -->

If using Visual Studio Code to edit Markdown files it can be a good idea
to install the markdownlint extension. It will help to do style checking.
The file [.markdownlint.json](/.markdownlint.json) is prepared with a default
set of rules which will automatically be used by the extension.

## Automatic formatting with VS Code

There is a VS Code workspace settings file within this project with formatting
settings matching the style guideline. That will make it possible inside VS Code
to press SHIFT+ALT+F, or press F1 and choose 'Format document' in the list. The
PowerShell code will then be formatted according to the Style Guideline
(although maybe not complete, but would help a long way).

### SQL Server products supported by resources

Any resource should be able to target at least all SQL Server versions that are
currently supported by Microsoft (also those in extended support).
Unless the functionality that the resource targets does not exist in a certain
SQL Server version.
There can also be other limitations that restrict the resource from targeting all
supported versions.

Those SQL Server products that are still supported can be listed at the
[Microsoft life cycle site](https://support.microsoft.com/en-us/lifecycle/search?alpha=SQL%20Server).

## Script Analyzer rules

There are several Script Analyzer rules to help with the development and review
process. Rules come from the modules **ScriptAnalyzer**, **DscResource.AnalyzerRules**,
**Indented.ScriptAnalyzerRules**, and **SqlServerDsc.AnalyzerRules**.

Some rules (but not all) are allowed to be overridden with a justification.

This is an example how to override a rule from the module **SqlServerDsc.AnalyzerRules**.

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('SqlServerDsc.AnalyzerRules\Measure-CommandsNeededToLoadSMO', '', Justification='The command Connect-Sql is called when Get-TargetResource is called')]
param ()
```

This is an example how to override a rule from the module **ScriptAnalyzer**.

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '', Justification='Because $global:DSCMachineStatus is used to trigger a Restart, either by force or when there are pending changes')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification='Because $global:DSCMachineStatus is only set, never used (by design of Desired State Configuration)')]
param ()
```

This is an example how to override a rule from the module **Indented.ScriptAnalyzerRules**.

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('AvoidThrowOutsideOfTry', '', Justification='Because the code throws based on an prior expression')]
param ()
```

## Design patterns

### Credentials that does not have password

Credential that needs to be passed to a DSC resource might include Manged
Service Account (MSA), Group Managed Service Account (gMSA), and built-in
accounts (e.g. 'NT AUTHORITY\NetworkService').

For a resource to support these types of accounts (credentials) the DSC
resource need to ignore the password part of the credential object when
it is passed to the DSC resource. We should not add separate parameters
for passing such account names.

_This was discussed in [issue #738](https://github.com/dsccommunity/SqlServerDsc/issues/738)_
_and [issue #1230](https://github.com/dsccommunity/SqlServerDsc/issues/1230)_.

### Naming convention

The DSC resources contained in SqlServerDsc use the following naming convention:

```naming
<Module Identifier>[<Component>][<Action>]<Scope>{<Feature>|<Property>}
```

The following list describes the components that make up a resource name and
lists possible names used for each of the components. The component names are
not limited to the names in this list.

- **Module Identifier**
  - **Sql**
- **Component**
  - **\<none\>** - Database Engine _(No component abbreviation)_
  - **AS** - Analysis Services
  - **IS** - Integration Services
  - **RS** - Reporting Services
- **Action** _(not required)_
  - **Setup**
  - **WaitFor**
- **Scope** - Where the action, feature, or property is being applied.
  - **AG** (AvailabilityGroup)
  - **Database**
  - **ServiceAccount**
  - **Windows**
- **Feature**
  - **AlwaysOn** - This is for the overall AlwaysOn feature
  - **Endpoint**
  - **Firewall**
  - **Network**
  - **Script**
- **Property** _(not required)_
  - **Alias**
  - **Configuration**
  - **Database**
  - **DatabaseMembership**
  - **DefaultLocation**
  - **Listener**
  - **Login**
  - **MaxDop**
  - **Memory**
  - **Owner**
  - **Permission**
  - **RecoveryModel**
  - **Replica**
  - **Replication**
  - **Role**
  - **SecureConnectionLevel**
  - **Service**
  - **State**

#### Example of Resource Naming

The `SqlEndpointPermission` resource name is built using the defined
naming structure using the following components.

- **Module Identifier**: Sql
- **Component**: \<blank\>
- **Action**: \<none\>
- **Scope**: Server
- **Feature**: Endpoint
- **Property**: Permission

### mof-based resource

A mof-based resource is a resource tha has the functions Get-, Set-, and
Test-TargetResource in a PowerShell module script file (.psm1) and a
schema.mof that describes the properties of the resource.

#### Folder and file structure

Please note that for the examples folder we don't use the 'DSC\_' prefix on the
resource folders.
This is to make those folders more user friendly, to resemble the name the user
would use in the configuration file.

```Text
source/DSCResources/DSC_SqlConfiguration/DSC_SqlConfiguration.psm1
source/DSCResources/DSC_SqlConfiguration/DSC_SqlConfiguration.schema.mof
source/DSCResources/DSC_SqlConfiguration/en-US/DSC_SqlConfiguration.strings.psd1
source/DSCResources/DSC_SqlConfiguration/README.md

source/Examples/Resources/SqlConfiguration/1-AddConfigurationOption.ps1
source/Examples/Resources/SqlConfiguration/2-RemoveConfigurationOption.ps1

tests/Unit/DSCResources/DSC_SqlConfiguration.Tests.ps1

tests/Integration/Resources/DSC_SqlConfiguration.config.ps1
tests/Integration/Resources/DSC_SqlConfiguration.Integration.Tests.ps1
```

##### Schema mof file

The class name should be prefixed with 'DSC\_Sql', e.g. _DSC_SqlConfiguration_.
Please note that the `FriendlyName` in the schema mof file should not contain the
prefix `DSC\_`.

```powershell
[ClassVersion("1.0.0.0"), FriendlyName("SqlConfiguration")]
class DSC_SqlConfiguration : OMI_BaseResource
{
    # Properties removed for readability.
};
```

### Composite or class-based resource

Any composite (with a Configuration) or class-based resources should be prefixed
with 'Sql'

### Localization

In each resource folder there should be, at least, a localization folder for
english language 'en-US'.

Read more about this in the [localization style guideline](https://dsccommunity.org/styleguidelines/localization/).

### Helper functions

Helper functions or wrapper functions that are used only by the resource can
preferably be placed in the resource module file. If the functions are of a
type that could be used by more than one resource, then the functions can also
be placed in the common module [SqlServerDsc.Common](https://github.com/dsccommunity/SqlServerDsc/blob/main/source/Modules/SqlServerDsc.Common)
module file.

If a helper function can be used by more than one DSC module it is preferably
that the helper function is added to the PowerShell module [DscResource.Common](https://github.com/dsccommunity/DscResource.Common).
Once the helper function is in a full release (not preview) then it can be
automatically be used by DSC resources in this module. This is because the
_DscResource.Common_ module is incorporating during the build phase.

### Unit tests

For a review of a Pull Request (PR) to start, all tests must pass without error.
If you need help to figure why some test don't pass, just write a comment in the
Pull Request (PR), or submit an issue, and somebody will come along and assist.

See the [testing guidelines][testing] for general instructions.

#### MOF resource unit tests

Put each MOF resource test in `tests/Unit/DSCResources`. Keep the `DSC_`
prefix in the file name and the resource module name. Class-based resource
tests stay in `tests/Unit/Classes`.

#### Using SMO stub classes

The [unit test setup][unit-setup] loads the [SMO stub types][smo] during
discovery. Only unit tests that create synthetic update packages or build
workbooks import _CommonTestHelper_. SMO types stay in the PowerShell
session. If you change `SMO.cs`, start a new session before you run the tests.

#### Using stub modules

Use [stub modules][stubs] to mock commands from _SQLPS_ and _SqlServer_
without installing those modules. The `Classes` and `DSCResources` folders
load the _SqlServer_ command stubs automatically. Shared cleanup removes
the stub module after each file runs.

[testing]: https://dsccommunity.org/guidelines/testing-guidelines/#running-tests
[unit-setup]: tests/Unit/Pester.BeforeContainer.ps1
[smo]: tests/Unit/Stubs/SMO.cs
[stubs]: tests/Unit/Stubs/README.md

### Integration tests

Add integration tests for public commands and DSC resources. For setup and
dependencies, see the [command test guide](tests/Integration/Commands/README.md)
or the [resource test guide](tests/Integration/Resources/README.md).

Each CI job runs tests in dependency order. For example, many resource tests
use the SQL Server instance that the _SqlSetup_ tests install. Check the
prerequisites for each SQL Server version that the test supports.

### Testing of examples files

When sending in a Pull Request (PR) all example files will be tested so they can
be compiled to a .mof file. If the tests find any errors the build will fail.

### Error handling

Each command decides whether it can continue after an error. Its caller
makes the same decision for its own work. This applies when a public
command in `source/Public` calls another public command or a private
function in `source/Private`. It also applies when a user calls the module.

#### Public commands and private functions

These rules apply to advanced functions with `[CmdletBinding()]`. The
_current function_ is the public command or private function you are
writing. It can call other commands, including other advanced functions.

<!-- markdownlint-disable MD013 - Line length -->

Situation | Action
--- | ---
The current function can still process other input items. | Report the failed item with `Write-Error` or `$PSCmdlet.WriteError()` and skip that item.
The current function cannot produce a valid result or safely continue. | Stop the current function with `$PSCmdlet.ThrowTerminatingError($errorRecord)`.
The current function depends on a cmdlet or advanced function. | Call it inside `try` with `-ErrorAction 'Stop'`.
The current function catches an error from a command it calls and cannot continue. | Use `$PSCmdlet.ThrowTerminatingError($_)` in `catch` to stop the current function and report the original error.

<!-- markdownlint-enable MD013 - Line length -->

Do not use `Write-Error -ErrorAction 'Stop'` to stop the current function.
It can also stop the calling script. Use **ErrorAction** on the required
cmdlet or advanced function.

Native executables do not support PowerShell common parameters. See
[Handle a native executable](#handle-a-native-executable).

The lookup and total size examples use sample data and the `New-Exception`
and `New-ErrorRecord` commands from _DscResource.Common_. Run them in order
in the same session. They do not require a SQL Server instance. In the
module, use a localized message and its ID for each new error.

##### Skip one item and continue the pipeline

A lookup can return the databases it finds. A missing database does not
invalidate the other results. The private function can report that name
with either `Write-Error` or `$PSCmdlet.WriteError()`. Both report a
non-terminating error by default and respect the caller's **ErrorAction**.

The difference matters when the caller checks `$?` immediately after
the pipeline. The example uses `$PSCmdlet.WriteError($errorRecord)`, so
the caller sees `$false` if a lookup fails. If you replace that line with
`Write-Error -ErrorRecord $errorRecord`, the caller can see `$true` even
though the function reported an error.

```powershell
Import-Module -Name DscResource.Common

function Get-ExampleDatabase
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [System.String]
        $Name
    )

    begin
    {
        $sizes = @{
            Sales     = 10
            Inventory = 20
        }
    }

    process
    {
        if (-not $sizes.ContainsKey($Name))
        {
            $message = "Database '$Name' does not exist. (GED0001)"
            $errorParameters = @{
                Exception     = New-Exception -Message $message
                ErrorCategory = 'ObjectNotFound'
                ErrorId       = 'GED0001'
                TargetObject  = $Name
            }

            $errorRecord = New-ErrorRecord @errorParameters
            $PSCmdlet.WriteError($errorRecord)
            return
        }

        return [PSCustomObject] @{
            Name   = $Name
            SizeMB = $sizes[$Name]
        }
    }
}

$names = @('Sales', 'Missing', 'Inventory')
$databases = $names | Get-ExampleDatabase -ErrorVariable lookupErrors
```

With the default error preference, `$databases` contains `Sales` and
`Inventory`. **ErrorVariable** collects the error for `Missing` in
`$lookupErrors`. With `-ErrorAction 'SilentlyContinue'`, the caller gets
the same results and error record without an error message on the screen.
With `-ErrorAction 'Stop'`, the pipeline stops at `Missing` before it
processes `Inventory`.

Use `return` in `process` to finish the current pipeline item. If the
block loops over an array, use `continue` inside the loop to skip only
the current array element. In a function without named blocks, use
`return` after reporting the error if there is no more work to do.

##### Stop a command that needs all results

A total for all requested databases would be wrong if a lookup failed.
The public command must stop before it calculates a partial total.

```powershell
function Get-SqlDscExampleTotalSize
{
    [CmdletBinding()]
    [OutputType([System.Int32])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String[]]
        $Name
    )

    try
    {
        $databases = $Name | Get-ExampleDatabase -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    $total = 0

    foreach ($database in $databases)
    {
        $total += $database.SizeMB
    }

    return $total
}

Get-SqlDscExampleTotalSize -Name 'Sales', 'Inventory'
Get-SqlDscExampleTotalSize -Name $names
'The script continues.'
```

The first call returns `30`. The second call reports the error for
`Missing` and returns no total. By default, the script continues at
the next statement. This is a _statement-terminating error_. It stops
the current pipeline, including any remaining input and the `end` block.

##### Let the caller decide what to do next

The location of `-ErrorAction 'Stop'` matters. On the lookup, it makes
the non-terminating error for `Missing` catchable. On the command that
calculates the total, it does not change the statement-terminating error
from `$PSCmdlet.ThrowTerminatingError()` into a script-terminating error.
With the default `$ErrorActionPreference` of `'Continue'`, the next line
still runs.

```powershell
Get-SqlDscExampleTotalSize -Name $names -ErrorAction 'Stop'
'The script continues.'
```

If the script needs the total, put the dependent work inside `try`.
If the call fails, PowerShell skips that work and runs `catch`. The
script can still do unrelated work after `catch`.

```powershell
try
{
    $size = Get-SqlDscExampleTotalSize -Name $names -ErrorAction 'Stop'
    "Total size in MB is $size."
}
catch
{
    "Cannot calculate the total. $($_.Exception.Message)"
}

'The script continues.'
```

##### Handle a failed prerequisite

A command that needs an elevated session must check it before it changes
state. For example, put this check in the `begin` block of an advanced
function that makes changes in `process`.

```powershell
begin
{
    try
    {
        Assert-ElevatedUser -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
```

The two parts of the check serve different purposes.

- `-ErrorAction 'Stop'` makes a non-terminating error catchable.
- `try` and `catch` also handle a statement-terminating error. For example,
  `Assert-ElevatedUser` uses `$PSCmdlet.ThrowTerminatingError()`. Passing
  `-ErrorAction 'Stop'` to the assertion alone can let the calling command
  continue after the failed check.

Do not use `return` in `begin` to stop the command. It exits only that
block. The `process` and `end` blocks can still run. Terminate the command
in `catch` so that neither block runs after the failed check.

##### Handle a native executable

Run the executable inside `try`. If it fails to start, propagate the
launch error in `catch`. In this case, `$LASTEXITCODE` can still contain
the previous program's success code.

Some programs use nonzero exit codes for success. When
`$PSNativeCommandUseErrorActionPreference` is `$true` and
`$ErrorActionPreference` is `'Stop'`, a nonzero exit code sends control
to `catch` before you can check the code.

For these programs, set `$PSNativeCommandUseErrorActionPreference` to
`$false` in a child scope. The call operator (`&`) creates the scope for
the script block. The caller's preference applies again when the block
exits, even if the executable fails to start.

This example shows part of an advanced function that needs only the exit
code. The function supplies the executable path and its arguments.

```powershell
try
{
    $exitCode = & {
        $PSNativeCommandUseErrorActionPreference = $false
        $null = & $executable @arguments
        $LASTEXITCODE
    }
}
catch
{
    $PSCmdlet.ThrowTerminatingError($_)
}
```

Compare `$exitCode` with the program's documented success codes. If the
code indicates a failure, report it and skip all dependent work.

##### Handle a .NET method exception

Use `try` and `catch` around a method call such as `$database.Create()`.
If the command cannot continue, pass `$_` to
`$PSCmdlet.ThrowTerminatingError()`. If only one independent item failed,
use `Write-Error -ErrorRecord $_` or `$PSCmdlet.WriteError($_)` and skip
that item. If you add a localized message, preserve the original exception with
`New-Exception -Message $message -ErrorRecord $_`.

##### Validate a parameter

Do not use `throw` in the body of a public command or private function.
In `[ValidateScript()]`, return `$false` to reject a value with the default
validation message. Use `throw` in the validation script when you need a
specific localized message.

```powershell
[Parameter()]
[ValidateScript({
        if (-not (Test-Path -LiteralPath $_))
        {
            throw ($script:localizedData.PathParameterInvalid -f $_)
        }

        return $true
    })]
[System.String]
$Path
```

#### Class-based DSC resources

A class method does not have its own `$PSCmdlet`. If the resource cannot
determine or enforce the desired state, use an exception helper from
_DscResource.Common_. Choose the helper that describes the failure.

- Use `New-ArgumentException` or `New-InvalidDataException` for invalid input.
- Use `New-ObjectNotFoundException` for a missing prerequisite.
- Use `New-InvalidOperationException` if an operation cannot complete.
- Use `New-InvalidResultException` if the result is invalid.
- Use `New-NotImplementedException` for an operation that is not implemented.

If database creation fails, pass the caught error record to
`New-InvalidOperationException` with a localized message. Without
**PassThru**, the helper reports a new terminating error. The message
includes the original exception text and `InnerException` is `$null`.

```powershell
try
{
    $database.Create()
}
catch
{
    $message = $this.localizedData.CreateDatabaseFailed -f $database.Name
    New-InvalidOperationException -Message $message -ErrorRecord $_
}
```

If a cmdlet or advanced function can report a non-terminating error, use
`-ErrorAction 'Stop'` inside `try` when the method requires it to succeed.
A non-terminating error alone does not stop the method or run `catch`.
