$PSVersion = $PSVersionTable.PSVersion.Major

Describe "Assert-DestinationNotInSource PS$PSVersion" {

    BeforeAll {
        . $PSScriptRoot/../HashCopy/Private/Assert-DestinationNotInSource.ps1

        $Source = Join-Path $TestDrive 'Source'
        New-Item -ItemType Directory (Join-Path $Source 'Inside') -Force
        New-Item (Join-Path $Source 'file.txt') -Force
        New-Item -ItemType Directory (Join-Path $TestDrive 'SourceSibling') -Force
    }

    It 'Throws when the destination is the same folder as the source, with or without -Recurse' -ForEach @(
        @{ Recurse = $true }
        @{ Recurse = $false }
    ) {
        { Assert-DestinationNotInSource -Source $Source -Destination $Source -Recurse:$Recurse } | Should -Throw '*is the same folder as the source*'
    }

    It 'Throws for the same folder when only one has a trailing separator' {
        { Assert-DestinationNotInSource -Source $Source -Destination (Join-Path $Source '/') } | Should -Throw '*is the same folder as the source*'
    }

    It 'Throws when the destination is inside the source and -Recurse is used' {
        { Assert-DestinationNotInSource -Source $Source -Destination (Join-Path $Source 'Inside') -Recurse } | Should -Throw '*is inside the source*'
    }

    It 'Throws when the destination is deeper inside the source and does not yet exist' {
        { Assert-DestinationNotInSource -Source $Source -Destination (Join-Path $Source 'Inside/New/Deeper') -Recurse } | Should -Throw '*is inside the source*'
    }

    It 'Does not throw when the destination is inside the source without -Recurse' {
        { Assert-DestinationNotInSource -Source $Source -Destination (Join-Path $Source 'Inside') } | Should -Not -Throw
    }

    It 'Does not throw for a folder whose name only starts with the source folder name' {
        { Assert-DestinationNotInSource -Source $Source -Destination (Join-Path $TestDrive 'SourceSibling') -Recurse } | Should -Not -Throw
    }

    It 'Does not throw when the destination contains the source' {
        { Assert-DestinationNotInSource -Source (Join-Path $Source 'Inside') -Destination $Source -Recurse } | Should -Not -Throw
    }

    It 'Does not throw when the source is a file' {
        { Assert-DestinationNotInSource -Source (Join-Path $Source 'file.txt') -Destination $Source -Recurse } | Should -Not -Throw
    }

    It 'Compares case-insensitively except on Linux' {
        $UpperDestination = (Join-Path $Source 'Inside').ToUpperInvariant()

        if ($IsLinux) {
            { Assert-DestinationNotInSource -Source $Source -Destination $UpperDestination -Recurse } | Should -Not -Throw
        }
        else {
            { Assert-DestinationNotInSource -Source $Source -Destination $UpperDestination -Recurse } | Should -Throw '*is inside the source*'
        }
    }
}
