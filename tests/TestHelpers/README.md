# Shared test helpers in _SqlServerDsc_

Follow the [Pester readability and approval rules][readability] and the
[implementation guidance][implementation]. Define shared test helpers as
functions in `tests/TestHelpers/CommonTestHelper.psm1`. Tests and pipelines
import the module and call its functions directly.

Limit CI functions in this module to agent preparation and log collection.
Keep build and test commands out of `tests/TestHelpers`. Run integration
tests from `azure-pipelines.yml` through the project test task.

[readability]: ../../.agents/skills/pester-tests/SKILL.md#test-readability
[implementation]: ../../.agents/skills/pester-tests/references/test-helpers.md
