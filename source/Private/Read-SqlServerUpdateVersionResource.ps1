<#
    .SYNOPSIS
        Reads the version resources of a Windows executable.

    .DESCRIPTION
        Reads only the PE headers and version resources, including the SQL
        Server package's language-neutral and English resources. The command
        does not load or run the executable.

    .PARAMETER FilePath
        Specifies the native path to the executable.

    .EXAMPLE
        Read-SqlServerUpdateVersionResource -FilePath 'C:\Updates\Update.exe'

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        Returns the embedded version strings without running the executable.
#>
function Read-SqlServerUpdateVersionResource
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $FilePath
    )

    $stream = $null
    $reader = $null
    $operationError = $null
    $maximumResourceBytes = 4194304
    $decodedBytes = 0
    $versionResources = [System.Collections.Generic.List[System.String]]::new()
    try
    {
        $stream = [System.IO.File]::Open($FilePath, 'Open', 'Read', 'Read')
        $reader = [System.IO.BinaryReader]::new($stream, [System.Text.Encoding]::UTF8, $true)

        if ($stream.Length -lt 64 -or $reader.ReadUInt16() -ne 0x5A4D)
        {
            return
        }

        $stream.Position = 0x3C
        $headerOffset = $reader.ReadUInt32()

        if ($headerOffset -gt $stream.Length - 24)
        {
            return
        }

        $stream.Position = $headerOffset
        if ($reader.ReadUInt32() -ne 0x4550)
        {
            return
        }

        $stream.Position = $headerOffset + 6
        $sectionCount = $reader.ReadUInt16()
        $stream.Position = $headerOffset + 20
        $optionalSize = $reader.ReadUInt16()
        $sectionTable = $headerOffset + 24 + $optionalSize
        if ($optionalSize -lt 120 -or $sectionCount -gt 96 -or $sectionTable + 40 * $sectionCount -gt $stream.Length)
        {
            return
        }

        $stream.Position = $headerOffset + 24
        $directoryOffset = switch ($reader.ReadUInt16())
        {
            0x10B
            {
                96
            }
            0x20B
            {
                112
            }
        }

        if ($null -eq $directoryOffset -or $optionalSize -lt $directoryOffset + 24)
        {
            return
        }

        # Resource data directory is entry 2 of the optional header.
        $stream.Position = $headerOffset + 24 + $directoryOffset + 16
        $resourceAddress = $reader.ReadUInt32()
        $resourceSize = $reader.ReadUInt32()

        if ($resourceAddress -eq 0 -or $resourceSize -lt 16 -or $resourceSize -gt $maximumResourceBytes)
        {
            return
        }

        $resourceBytes = $null
        for ($sectionIndex = 0; $sectionIndex -lt $sectionCount; $sectionIndex++)
        {
            $stream.Position = $sectionTable + 40 * $sectionIndex + 12
            $sectionAddress = $reader.ReadUInt32()
            $sectionSize = $reader.ReadUInt32()
            $sectionOffset = $reader.ReadUInt32()
            $relativeAddress = [System.Int64] $resourceAddress - $sectionAddress
            if ($relativeAddress -ge 0 -and $relativeAddress + $resourceSize -le $sectionSize)
            {
                $fileOffset = $sectionOffset + $relativeAddress
                if ($fileOffset + $resourceSize -gt $stream.Length)
                {
                    return
                }

                $stream.Position = $fileOffset
                $resourceBytes = $reader.ReadBytes($resourceSize)
                break
            }
        }

        if ($null -eq $resourceBytes -or $resourceBytes.Length -ne $resourceSize)
        {
            return
        }

        # Share the entry budget across every directory in the resource section.
        # Distinct directory offsets can cover some of the same entries.
        $remainingEntries = [System.Management.Automation.PSReference]::new(
            [System.Math]::Floor($resourceBytes.Length / 8)
        )

        # Each directory uses the same fixed header and eight-byte entries.
        $readDirectory = {
            param
            (
                [Parameter()]
                [System.Int64]
                $Offset
            )

            if ($Offset -lt 0 -or $Offset + 16 -gt $resourceBytes.Length)
            {
                return
            }

            $namedCount = [System.BitConverter]::ToUInt16($resourceBytes, $Offset + 12)
            $idCount = [System.BitConverter]::ToUInt16($resourceBytes, $Offset + 14)
            $entryCount = $namedCount + $idCount
            $firstEntry = $Offset + 16
            $lastEntry = $firstEntry + 8 * $entryCount

            if ($lastEntry -gt $resourceBytes.Length)
            {
                return
            }

            $remainingEntries.Value -= $entryCount
            if ($remainingEntries.Value -lt 0)
            {
                return
            }

            for ($entryOffset = $firstEntry; $entryOffset -lt $lastEntry; $entryOffset += 8)
            {
                $entryAddress = [System.BitConverter]::ToUInt32($resourceBytes, $entryOffset + 4)
                [PSCustomObject] @{
                    Id = [System.BitConverter]::ToUInt32($resourceBytes, $entryOffset)
                    IsDirectory = $entryAddress -gt 0x7FFFFFFF
                    Offset = $entryAddress -band 0x7FFFFFFF
                }
            }
        }

        # RT_VERSION (16) contains name directories, then language entries.
        $visitedDirectories = [System.Collections.Generic.HashSet[System.UInt32]]::new()
        $null = $visitedDirectories.Add(0)
        $resourceType = @(& $readDirectory 0 | Where-Object -FilterScript { $_.Id -eq 16 -and $_.IsDirectory })
        if ($resourceType.Count -ne 1 -or -not $visitedDirectories.Add($resourceType[0].Offset))
        {
            return
        }

        foreach ($nameEntry in & $readDirectory $resourceType[0].Offset)
        {
            if (-not $nameEntry.IsDirectory)
            {
                continue
            }

            if (-not $visitedDirectories.Add($nameEntry.Offset))
            {
                return
            }

            foreach ($languageEntry in & $readDirectory $nameEntry.Offset)
            {
                if ($languageEntry.IsDirectory -or ($languageEntry.Offset + 16) -gt $resourceBytes.Length)
                {
                    continue
                }

                $dataAddress = [System.BitConverter]::ToUInt32($resourceBytes, $languageEntry.Offset)
                $dataLength = [System.BitConverter]::ToUInt32($resourceBytes, $languageEntry.Offset + 4)
                $dataOffset = [System.Int64] $dataAddress - $resourceAddress

                if ($dataOffset -ge 0 -and $dataLength -ge 6 -and $dataOffset + $dataLength -le $resourceBytes.Length)
                {
                    # Overlapping data ranges can decode the same bytes more than once.
                    # Round up for the replacement character from an odd byte count.
                    $decodedBytes += $dataLength + ($dataLength % 2)
                    if ($decodedBytes -gt $maximumResourceBytes)
                    {
                        return
                    }

                    $versionResources.Add([System.Text.Encoding]::Unicode.GetString($resourceBytes, $dataOffset, $dataLength))
                }
            }

            if ($remainingEntries.Value -lt 0)
            {
                return
            }
        }
    }
    catch
    {
        $operationError = $_
    }
    finally
    {
        foreach ($readResource in @($reader, $stream))
        {
            if ($null -eq $readResource)
            {
                continue
            }

            try
            {
                $readResource.Dispose()
            }
            catch
            {
                if ($null -eq $operationError)
                {
                    $operationError = $_
                }
                else
                {
                    $message = $script:localizedData.Read_SqlServerUpdateBuildReference_CleanupFailed -f $operationError, $_
                    $recommendedAction = if ($null -ne $operationError.ErrorDetails)
                    {
                        $operationError.ErrorDetails.RecommendedAction
                    }

                    $operationError.ErrorDetails = [System.Management.Automation.ErrorDetails]::new($message)
                    $operationError.ErrorDetails.RecommendedAction = $recommendedAction
                }
            }
        }
        # Report cleanup failure even if parsing returned early for an
        # executable without supported version resources.
        if ($null -ne $operationError)
        {
            $PSCmdlet.ThrowTerminatingError($operationError)
        }
    }

    $versionResources | ForEach-Object -Process { $_ }
}
