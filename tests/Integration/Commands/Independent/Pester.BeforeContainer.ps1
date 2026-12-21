#pester:no-inherit
<#
    .SYNOPSIS
        Loads command dependencies without acquiring prerequisite media.

    .DESCRIPTION
        Tests in this folder download their own media. Stop folder-hook inheritance
        so a prerequisite download failure cannot block these independent tests.
        Reuse the command bootstrap for module installation and runtime imports.

    .EXAMPLE
        Pester loads this hook before the independent media-command suite.

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
BeforeDiscovery {
    Import-Module -Name 'DscResource.Test' -ErrorAction 'Stop'
}

. "$PSScriptRoot/../Pester.BeforeContainer.ps1"
