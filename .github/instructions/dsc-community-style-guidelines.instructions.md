---
description: Core DSC community guidelines for AI development.
applyTo: "**"
---

# DSC Community Guidelines

## Development terminology

- A **public command** is a function the module exports for users.
- A **private function** is a function the module uses internally and
  does not export.
- A **resource** is a class-based DSC resource.

Use **function** when a rule applies to both public commands and private
functions. When a rule applies to only one, use the full term.

## Build & Test Workflow Requirements
- Run PowerShell script files from repository root
- Run `./build.ps1 -Tasks noop` once per `pwsh` session to set up the build
  and test environment.
- If setup, the build, or a test reports a missing project dependency, run
  `./build.ps1 -ResolveDependency -Tasks noop` once. Retry the failed step.
- Build project before running tests: `./build.ps1 -Tasks build`
- When you change how CI runs tests, follow the [project runner rules][runner].
- Run local tests in a new `pwsh` session with the project's test command.
  If the project specifies no local command, use
  `Invoke-Pester -Path @({test paths}) -Output Detailed`.

[runner]: ../../.agents/skills/pester-tests/SKILL.md#use-the-project-test-runner

## File Organization
- Public commands: `source/Public/{CommandName}.ps1`
- Private functions: `source/Private/{FunctionName}.ps1`
- Classes: `source/Classes/{DependencyGroupNumber}.{ClassName}.ps1`
- Enums: `source/Enum/{DependencyGroupNumber}.{EnumName}.ps1`
- Class, public command, and private function unit tests use
  `tests/Unit/{Classes|Public|Private}/{Name}.Tests.ps1`.
- MOF resource unit tests: `tests/Unit/DSCResources/DSC_{Name}.Tests.ps1`
- Integration tests: `tests/Integration/Commands/{CommandName}.Integration.Tests.ps1`

## Requirements
- Follow instructions over existing code patterns
- Follow PowerShell style and test guideline instructions strictly
- Update the Unreleased section of `CHANGELOG.md` in every pull request.
- Prefer reusable public commands. Check _DscResource.Common_ before you
  create a private function for internal logic that multiple callers need.
- Create DSC resources as PowerShell classes. Before you create a resource
  or convert a MOF-based resource, invoke the `create-dsc-resource` skill.
- Add unit tests only for production code in `source/`. This includes public
  commands, private functions, classes, and DSC resources.
- Use temporary inputs to verify code outside `source/`. This includes
  test helpers, build scripts, and scripts in agent skills.
- Add integration tests for all public commands and resources
