function Get-FileChangeStatus {
    <#
        .SYNOPSIS
            Returns whether a source file is New, Changed or Unchanged compared to its destination file.

        .DESCRIPTION
            Files are only hashed when it is necessary to determine whether they differ. A destination file that does not
            exist is New, and one whose size differs from the source file is Changed, without either file being hashed.
            Only when both files exist and are the same size are their hashes computed and compared.

        .PARAMETER SourceFile
            The source file.

        .PARAMETER DestFile
            The path of the equivalent destination file, which may or may not exist.

        .PARAMETER Algorithm
            The hash algorithm to pass to Get-FileHash.

        .EXAMPLE
            Get-FileChangeStatus -SourceFile (Get-Item C:\Some\File.txt) -DestFile D:\Some\File.txt -Algorithm SHA256
    #>
    [cmdletbinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [System.IO.FileInfo]
        $SourceFile,

        [Parameter(Mandatory)]
        [string]
        $DestFile,

        [Parameter(Mandatory)]
        [string]
        $Algorithm
    )

    if (-not (Test-Path -LiteralPath $DestFile)) {
        Write-Verbose "New file: $($SourceFile.FullName)"
        return 'New'
    }

    #-Force so that hidden destination files (which Test-Path finds) can also be retrieved.
    $DestItem = Get-Item -LiteralPath $DestFile -Force

    if ($DestItem.Length -ne $SourceFile.Length) {
        Write-Verbose "Changed file (size differs): $($SourceFile.FullName)"
        return 'Changed'
    }

    $SourceHash = (Get-FileHash -LiteralPath $SourceFile.FullName -Algorithm $Algorithm).Hash
    $DestHash = (Get-FileHash -LiteralPath $DestFile -Algorithm $Algorithm).Hash

    if ($SourceHash -ne $DestHash) {
        Write-Verbose "Changed file (hash differs): $($SourceFile.FullName)"
        return 'Changed'
    }

    return 'Unchanged'
}
