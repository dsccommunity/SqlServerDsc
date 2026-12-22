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
discovery and imports _CommonTestHelper_ before each test file runs.
SMO types stay in the PowerShell session. If you change `SMO.cs`, start
a new session before you run the tests.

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

### Class-based DSC resource

#### Terminating Error

A terminating error is an error that prevents the resource to continue further.
If a DSC resource shall throw an terminating error the commands of the module
**DscResource.Common** shall be used primarily; [`New-ArgumentException`](https://github.com/dsccommunity/DscResource.Common#new-invalidargumentexception),
[`New-InvalidDataException`](https://github.com/dsccommunity/DscResource.Common#new-invaliddataexception),
[`New-InvalidOperationException`](https://github.com/dsccommunity/DscResource.Common#new-invalidoperationexception),
[`New-InvalidResultException`](https://github.com/dsccommunity/DscResource.Common#new-invalidresultexception),
or [`New-NotImplementedException`](https://github.com/dsccommunity/DscResource.Common#new-notimplementedexception).
If neither of those commands works in the scenario then `throw` shall be used.

### Commands

Commands are publicly exported commands from the module, and the source for
commands are located in the folder `./source/Public`.

#### Error Handling Guidelines

Public commands should primarily use `Write-Error` for error handling, as it
provides the most flexible and predictable behavior for callers. The statement
`throw` shall never be used in public commands except within parameter
validation attributes like `[ValidateScript()]` where it is the only valid
mechanism for validation failures.

##### When to Use Write-Error

Use `Write-Error` in most scenarios where a public command encounters an error:

- **Validation failures**: When input parameters fail validation
- **Resource not found**: When a requested resource doesn't exist
- **Operation failures**: When an operation cannot be completed
- **Permission issues**: When access is denied

`Write-Error` generates a non-terminating error by default, allowing the caller
to control behavior via the `-ErrorAction` parameter. This is the expected
PowerShell pattern.

**Example**: A command that retrieves a database returns an error if not found:

```powershell
if (-not $databaseExist)
{
    $errorMessage = $script:localizedData.MissingDatabase -f $DatabaseName

    Write-Error -Message $errorMessage -Category 'ObjectNotFound' -ErrorId 'GSD0001' -TargetObject $DatabaseName

    return
}
```

The caller controls the behavior:

```powershell
# Returns $null, continues execution (non-terminating)
$db = Get-Database -Name 'NonExistent'

# Throws terminating error, stops execution
$db = Get-Database -Name 'NonExistent' -ErrorAction 'Stop'
```

> [!IMPORTANT]
> Use `return` after `Write-Error` only for non-terminating errors (no `-ErrorAction 'Stop'`)
> to stop further processing in the current function. Omit `return` when using
> `-ErrorAction 'Stop'`, as execution stops automatically.

##### Error Handling in Public Commands

**Always use `Write-Error` in public commands.** For errors that should terminate execution:

```powershell
function Get-Database
{
    [CmdletBinding()]
    param ([Parameter(Mandatory = $true)] [System.String] $Name)

    if (-not (Test-DatabaseExists $Name))
    {
        Write-Error -Message "Database '$Name' not found" `
            -Category ObjectNotFound `
            -ErrorId 'GD0001' `
            -TargetObject $Name `
            -ErrorAction 'Stop'
    }

    # Continue processing...
}
```

With this pattern:
- The error terminates execution (stops the function and the caller)
- Callers don't need special error handling
- Standard PowerShell behavior - simple and predictable

##### Why Not $PSCmdlet.ThrowTerminatingError?

The `$PSCmdlet.ThrowTerminatingError()` method creates **command-terminating** errors,
not script-terminating errors. The calling function continues executing after the error
unless the caller uses `$ErrorActionPreference = 'Stop'` or try-catch:

```powershell
function Get-Something
{
    $PSCmdlet.ThrowTerminatingError(...)  # Stops Get-Something
}

function Start-Operation
{
    Get-Something  # Error occurs
    Write-Output 'Continues'  # BUG: This executes!
}
```

**Do not use `$PSCmdlet.ThrowTerminatingError()` in public commands.** It may be used
in private functions where the behavior is well understood by internal callers only.

##### Exception Handling in Commands

When catching exceptions in try-catch blocks, use `Write-Error` with the original exception.

**For terminating errors** (execution should stop):

```powershell
try
{
    $database.Create()
}
catch
{
    $errorMessage = $script:localizedData.CreateDatabaseFailed -f $DatabaseName

    Write-Error -Message $errorMessage `
        -Category 'InvalidOperation' `
        -ErrorId 'CD0001' `
        -TargetObject $DatabaseName `
        -Exception $_.Exception `
        -ErrorAction 'Stop'
}
```

**For non-terminating errors** (allow caller to control):

```powershell
try
{
    $database.Create()
}
catch
{
    $errorMessage = $script:localizedData.CreateDatabaseFailed -f $DatabaseName

    Write-Error -Message $errorMessage `
        -Category 'InvalidOperation' `
        -ErrorId 'CD0001' `
        -TargetObject $DatabaseName `
        -Exception $_.Exception

    return
}
```

##### Parameter Validation with ValidateScript

When using `[ValidateScript()]` attribute, use `throw` for validation failures
(this is the only mechanism that works within validation attributes):

```powershell
[Parameter()]
[ValidateScript({
        if (-not (Test-Path -Path $_))
        {
            throw ($script:localizedData.PathParameterInvalid -f $_)
        }

        return $true
    })]
[System.String]
$Path
```

##### Pipeline Processing Considerations

For commands that accept pipeline input and process multiple items, use
`Write-Error` to allow processing to continue for remaining items:

```powershell
process
{
    foreach ($item in $Items)
    {
        if (-not (Test-ItemValid $item))
        {
            Write-Error -Message "Invalid item: $item" -Category 'InvalidData' -ErrorId 'PI0001' -TargetObject $item
            continue
        }

        # Process valid items
        Process-Item $item
    }
}
```

The caller can control whether to stop on first error or continue:

```powershell
# Continue processing all items, collect errors
$results = $items | Process-Items

# Stop on first error
$results = $items | Process-Items -ErrorAction 'Stop'
```

##### Summary

| Scenario | Use | Notes |
| --- | --- | --- |
| Terminating errors in public commands | `Write-Error` with `-ErrorAction 'Stop'` | Simple and standard PowerShell behavior |
| Non-terminating errors in public commands | `Write-Error` without `-ErrorAction` | Allows caller to control termination via `-ErrorAction` |
| Pipeline processing with multiple items | `Write-Error` without `-ErrorAction` | Allows processing to continue for remaining items |
| Catching .NET method exceptions | try-catch with `Write-Error` | .NET exceptions are always caught automatically |
| Parameter validation in `[ValidateScript()]` | `throw` | Only valid option within validation attributes |
| Private functions (internal use only) | `Write-Error` or `$PSCmdlet.ThrowTerminatingError()` | Behavior is understood by internal callers |
| Public commands | Never use `throw` or `$PSCmdlet.ThrowTerminatingError()` | Use `Write-Error` instead |
