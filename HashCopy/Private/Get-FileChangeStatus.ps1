function Get-FileChangeStatus {
    <#
        .SYNOPSIS
            Returns whether a source file is New, Changed or Unchanged compared to its destination file, and why.

        .DESCRIPTION
            Files are only hashed when it is necessary to determine whether they differ. A destination file that does not
            exist is New, and one whose size differs from the source file is Changed, without either file being hashed.
            Only when both files exist and are the same size are their hashes computed and compared.

            Returns an object with the following properties:

            Status          : New, Changed or Unchanged.
            Reason          : NotInDestination, SizeDiffers, HashDiffers or $null (when Unchanged).
            SourceHash      : The source file hash, or $null if the files were not hashed.
            DestinationHash : The destination file hash, or $null if the files were not hashed.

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
    [OutputType([pscustomobject])]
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

    $Result = [pscustomobject]@{
        Status          = 'Unchanged'
        Reason          = $null
        SourceHash      = $null
        DestinationHash = $null
    }

    if (-not (Test-Path -LiteralPath $DestFile)) {
        Write-Verbose "New file: $($SourceFile.FullName)"
        $Result.Status = 'New'
        $Result.Reason = 'NotInDestination'
        return $Result
    }

    #-Force so that hidden destination files (which Test-Path finds) can also be retrieved.
    $DestItem = Get-Item -LiteralPath $DestFile -Force

    if ($DestItem.Length -ne $SourceFile.Length) {
        Write-Verbose "Changed file (size differs): $($SourceFile.FullName)"
        $Result.Status = 'Changed'
        $Result.Reason = 'SizeDiffers'
        return $Result
    }

    $Result.SourceHash = (Get-FileHash -LiteralPath $SourceFile.FullName -Algorithm $Algorithm).Hash
    $Result.DestinationHash = (Get-FileHash -LiteralPath $DestFile -Algorithm $Algorithm).Hash

    if ($Result.SourceHash -ne $Result.DestinationHash) {
        Write-Verbose "Changed file (hash differs): $($SourceFile.FullName)"
        $Result.Status = 'Changed'
        $Result.Reason = 'HashDiffers'
    }

    return $Result
}
