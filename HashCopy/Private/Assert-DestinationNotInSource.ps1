function Assert-DestinationNotInSource {
    <#
        .SYNOPSIS
            Throws if the destination folder is the same as a source folder, or inside one that is being searched recursively.

        .DESCRIPTION
            Copying a folder into a subfolder of itself with -Recurse copies the destination's own contents back into it, nesting
            another level deeper on every run. Copying a folder onto itself does nothing useful. Both are almost certainly mistakes,
            so are refused before anything is copied (or, for Compare-FileHash, compared).

        .PARAMETER Source
            A resolved source path that will be searched for files. A file (rather than folder) source is never a problem.

        .PARAMETER Destination
            The resolved destination folder path.

        .PARAMETER Recurse
            Whether Source will be searched recursively.

        .EXAMPLE
            Assert-DestinationNotInSource -Source C:\Some\Files -Destination C:\Some\Files\Backup -Recurse

            Throws, since the destination is inside the source and the source is being searched recursively.
    #>
    [cmdletbinding()]
    param(
        [Parameter(Mandatory)]
        [string]
        $Source,

        [Parameter(Mandatory)]
        [string]
        $Destination,

        [switch]
        $Recurse
    )

    if (-not (Test-Path -LiteralPath $Source -PathType Container)) {
        return
    }

    $Separators = [char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)
    $Comparison = if ($IsLinux) { [StringComparison]::Ordinal } else { [StringComparison]::OrdinalIgnoreCase }

    #TrimEnd so that a trailing separator does not affect the comparison, but not for a root such as C:\ or /, which needs it.
    $SourceFull = [System.IO.Path]::GetFullPath($Source)
    $DestFull = [System.IO.Path]::GetFullPath($Destination)
    if ($SourceFull.TrimEnd($Separators)) { $SourceFull = $SourceFull.TrimEnd($Separators) }
    if ($DestFull.TrimEnd($Separators)) { $DestFull = $DestFull.TrimEnd($Separators) }

    if ($DestFull.Equals($SourceFull, $Comparison)) {
        throw "The destination '$DestFull' is the same folder as the source '$SourceFull'."
    }

    $SourcePrefix = $SourceFull.TrimEnd($Separators) + [System.IO.Path]::DirectorySeparatorChar

    if ($Recurse -and $DestFull.StartsWith($SourcePrefix, $Comparison)) {
        throw "The destination '$DestFull' is inside the source '$SourceFull', which is being searched with -Recurse. This would copy the destination into itself, nesting deeper on every run. Choose a destination outside the source."
    }
}
