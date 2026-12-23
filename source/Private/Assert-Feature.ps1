<#
    .SYNOPSIS
        Assert that a feature is supported by a Microsoft SQL Server major version.

    .DESCRIPTION
        Assert that a feature is supported by a Microsoft SQL Server major version.

    .PARAMETER Feature
       Specifies the feature to evaluate.

    .PARAMETER ProductVersion
       Specifies the product version of the Microsoft SQL Server. At minimum the
       major version must be provided.

    .EXAMPLE
        Assert-Feature -Feature 'RS' -ProductVersion '14'

        Throws an exception if the feature is not supported.

    .INPUTS
        `System.String[]`

        Accepts an array of feature names via the pipeline.

    .OUTPUTS
        None.
#>
function Assert-Feature
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [System.String[]]
        $Feature,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ProductVersion
    )

    process
    {
        foreach ($currentFeature in $Feature)
        {
            try
            {
                $isFeatureSupported = Test-SqlDscIsSupportedFeature -Feature $currentFeature -ProductVersion $ProductVersion -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            if (-not $isFeatureSupported)
            {
                $errorParameters = @{
                    Exception     = New-Exception -Message ($script:localizedData.Feature_Assert_NotSupportedFeature -f $currentFeature, $ProductVersion)
                    ErrorId       = 'AF0001'
                    ErrorCategory = 'InvalidOperation'
                    TargetObject  = $currentFeature
                }

                $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
            }
        }
    }
}
