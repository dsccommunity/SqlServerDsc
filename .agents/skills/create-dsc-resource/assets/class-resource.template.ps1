<#
    .SYNOPSIS
        Manage a named example item.

    .DESCRIPTION
        Create, update or remove an item. Omit Enabled to keep its current setting.

    .PARAMETER Name
        Specify the name that identifies the item.

    .PARAMETER Ensure
        Use Present to manage the item or Absent to remove it. The default is Present.

    .PARAMETER Enabled
        Set this property to $true to enable the item or $false to disable it.
        If you omit it during creation, the product selects the default.

    .EXAMPLE
        ExampleItem 'ManageExample'
        {
            Name    = 'Example'
            Enabled = $false
        }
#>
[DscResource(RunAsCredential = 'Optional')]
class ExampleItem : ResourceBase
{
    [DscProperty(Key)]
    [System.String]
    $Name

    [DscProperty()]
    [Ensure]
    $Ensure = [Ensure]::Present

    [DscProperty()]
    [Nullable[System.Boolean]]
    $Enabled

    ExampleItem () : base ($PSScriptRoot)
    {
        # Preserve inherited exclusions. Name identifies the item and cannot change.
        $this.ExcludeDscProperties += @('Name')
    }

    # Keep both overloads for resources that can enumerate their objects.
    static [ExampleItem[]] Export()
    {
        return [ExampleItem]::new().ExportInstances($null)
    }

    static [ExampleItem[]] Export([ExampleItem] $filteringInstance)
    {
        return [ExampleItem]::new().ExportInstances($filteringInstance)
    }

    # SqlResourceBase already implements this method. Its subclasses return
    # [System.Collections.Hashtable[]] from ExportFromServer($server).
    hidden [ResourceBase[]] ExportInstances([ResourceBase] $filteringInstance)
    {
        $lookup = @{}
        if ($null -ne $filteringInstance)
        {
            if ($null -ne $filteringInstance.Enabled -or $filteringInstance.Ensure -ne [Ensure]::Present)
            {
                New-ArgumentException -ArgumentName 'filteringInstance' -Message $this.localizedData.UnsupportedExportFilter
            }

            if ($null -ne $filteringInstance.Name)
            {
                if ([System.String]::IsNullOrWhiteSpace($filteringInstance.Name))
                {
                    New-ArgumentException -ArgumentName 'Name' -Message $this.localizedData.BlankExportName
                }

                $lookup.Name = $filteringInstance.Name
            }
        }

        try
        {
            $items = Get-ExampleItem @lookup -ErrorAction 'Stop'
            $results = foreach ($item in $items)
            {
                # Supply all keys and mandatory settings. Keep a login name when it is a required key.
                # Omit connection-only inputs, authentication usernames, credentials and passwords.
                $properties = @{
                    Name    = $item.Name
                    Enabled = $item.IsEnabled
                }

                # Use $this.NewExportInstance($properties) if the selected base provides it.
                [ExampleItem] $properties
            }

            return @($results)
        }
        catch
        {
            throw $this.localizedData.ExportFailed
        }
    }

    [ExampleItem] Get()
    {
        return ([ResourceBase] $this).Get()
    }

    [System.Boolean] Test()
    {
        return ([ResourceBase] $this).Test()
    }

    [void] Set()
    {
        ([ResourceBase] $this).Set()
    }

    # Optional. ResourceBase caches the keys before it normalizes the desired state.
    hidden [void] NormalizeProperties([System.Collections.Hashtable] $properties)
    {
        if ($properties.Ensure -eq [Ensure]::Absent)
        {
            $properties.Clear()
            $properties.Ensure = [Ensure]::Absent
        }
    }

    # Optional. This command checks name syntax independently of item existence.
    hidden [void] AssertProperties([System.Collections.Hashtable] $properties)
    {
        try
        {
            $validName = Test-ExampleItemName -Name $this.Name -ErrorAction 'Stop'
        }
        catch
        {
            throw
        }

        if (-not $validName)
        {
            throw ($this.localizedData.InvalidItemName -f $this.Name)
        }
    }

    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        # This command returns one item, no output for absence, or a localized error.
        try
        {
            $item = Get-ExampleItem -Name $properties.Name -ErrorAction 'Stop'
        }
        catch
        {
            throw
        }

        $currentState = @{
            Name   = $properties.Name
            Ensure = [Ensure]::Absent
        }

        if ($null -ne $item)
        {
            $currentState.Ensure = [Ensure]::Present
            $currentState.Enabled = $item.IsEnabled
        }

        return $currentState
    }

    hidden [void] Modify([System.Collections.Hashtable] $properties)
    {
        # ResourceBase supplies only the properties that differ.
        try
        {
            if ($properties.ContainsKey('Ensure'))
            {
                if ($properties.Ensure -eq [Ensure]::Absent)
                {
                    Remove-ExampleItem -Name $this.Name -Confirm:$false -ErrorAction 'Stop'
                    return
                }

                $createParameters = @{
                    Name = $this.Name
                }

                if ($null -ne $this.Enabled)
                {
                    $createParameters.Enabled = $this.Enabled
                }

                New-ExampleItem @createParameters -Confirm:$false -ErrorAction 'Stop'
                return
            }

            if ($properties.ContainsKey('Enabled'))
            {
                Set-ExampleItem -Name $this.Name -Enabled $properties.Enabled -Confirm:$false -ErrorAction 'Stop'
            }
        }
        catch
        {
            # The example commands supply localized errors.
            throw
        }
    }
}
