function Get-WildcardRoot {
    <#
        .SYNOPSIS
            Returns the resolved folder path that precedes the first wildcard in a path, or $null if the path contains no wildcards.

        .DESCRIPTION
            When a -Path containing wildcards is resolved, each matching item would otherwise become its own source root, causing
            any subfolder structure beneath the wildcard to be lost (flattened) in the destination. Using the portion of the path
            before the first wildcard as the root instead preserves that structure, consistent with how Copy-Item behaves.

        .PARAMETER Path
            The path (which may contain wildcard characters) to get the root of.

        .EXAMPLE
            Get-WildcardRoot -Path 'C:\Some\Files\*\logs'

            Returns 'C:\Some\Files'.
    #>
    [cmdletbinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string]
        $Path
    )

    if (-not [WildcardPattern]::ContainsWildcardCharacters($Path)) {
        return $null
    }

    $Root = $Path

    while ($Root -and [WildcardPattern]::ContainsWildcardCharacters($Root)) {
        $Root = Split-Path -Path $Root -Parent
    }

    #A relative path with a wildcard in its first segment (e.g. *.txt) has no parent, so is relative to the current location.
    if (-not $Root) {
        $Root = '.'
    }

    #The root contains no wildcard characters, so -LiteralPath is safe. ProviderPath gives the underlying filesystem path
    #even if a PSDrive was specified, to match the form of the FullName paths returned by Get-ChildItem.
    return (Resolve-Path -LiteralPath $Root).ProviderPath
}
