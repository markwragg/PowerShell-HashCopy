$PSVersion = $PSVersionTable.PSVersion.Major

Describe "Get-WildcardRoot PS$PSVersion" {

    BeforeAll {
        . $PSScriptRoot/../HashCopy/Private/Get-WildcardRoot.ps1

        $Root = Join-Path $TestDrive 'Root'
        New-Item -ItemType Directory (Join-Path $Root 'Sub') -Force
    }

    It 'Returns $null for a path with no wildcards' {
        Get-WildcardRoot -Path $Root | Should -BeNullOrEmpty
    }

    It 'Returns the parent folder for <Name>' -ForEach @(
        @{ Name = 'a trailing *'; Child = '*' }
        @{ Name = 'a file name wildcard'; Child = '*.txt' }
        @{ Name = 'a ? wildcard'; Child = 'Su?' }
        @{ Name = 'a [ ] wildcard'; Child = 'S[u]b' }
        @{ Name = 'a wildcard mid-path'; Child = '*/logs' }
    ) {
        Get-WildcardRoot -Path (Join-Path $Root $Child) | Should -Be (Convert-Path -LiteralPath $Root)
    }

    It 'Returns the folder before the first wildcard when there are several' {
        Get-WildcardRoot -Path (Join-Path $Root 'Sub/*/x/*.txt') | Should -Be (Convert-Path -LiteralPath (Join-Path $Root 'Sub'))
    }

    It 'Returns the filesystem path rather than the PSDrive path' {
        Get-WildcardRoot -Path 'TestDrive:/Root/*' | Should -Be (Convert-Path -LiteralPath $Root)
    }

    It 'Returns the current location for a relative path with a wildcard in its first segment' {
        Push-Location -LiteralPath $Root
        try {
            Get-WildcardRoot -Path '*.txt' | Should -Be (Convert-Path -LiteralPath $Root)
        }
        finally {
            Pop-Location
        }
    }
}
