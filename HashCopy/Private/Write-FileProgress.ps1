function Write-FileProgress {
    <#
        .SYNOPSIS
            Writes a progress record for the file being processed, at most every 250 milliseconds.

        .DESCRIPTION
            Write-Progress is slow, particularly on Windows PowerShell 5.1, so calling it for every file of a large tree can add
            noticeably to the time taken. This only writes a progress record when at least 250ms has passed since the last one
            (as measured by the supplied stopwatch), or for the first file.

        .PARAMETER Activity
            The progress activity (the calling cmdlet's name).

        .PARAMETER Source
            The source path being processed, shown in the progress status.

        .PARAMETER Index
            The zero-based index of the file being processed.

        .PARAMETER Count
            The total number of files in the source path.

        .PARAMETER File
            The path of the file being processed.

        .PARAMETER Stopwatch
            A running stopwatch, restarted each time a progress record is written.

        .EXAMPLE
            Write-FileProgress -Activity 'Copy-FileHash' -Source C:\Files -Index 0 -Count 10 -File C:\Files\a.txt -Stopwatch $Stopwatch
    #>
    [cmdletbinding()]
    param(
        [Parameter(Mandatory)]
        [string]
        $Activity,

        [Parameter(Mandatory)]
        [string]
        $Source,

        [Parameter(Mandatory)]
        [int]
        $Index,

        [Parameter(Mandatory)]
        [int]
        $Count,

        [Parameter(Mandatory)]
        [string]
        $File,

        [Parameter(Mandatory)]
        [System.Diagnostics.Stopwatch]
        $Stopwatch
    )

    if ($Index -ne 0 -and $Stopwatch.ElapsedMilliseconds -lt 250) {
        return
    }

    $ProgressParams = @{
        Id               = 1
        Activity         = $Activity
        Status           = "File $($Index + 1) of $Count in $Source"
        CurrentOperation = $File
        PercentComplete  = [int](($Index / [math]::Max($Count, 1)) * 100)
    }
    Write-Progress @ProgressParams

    $Stopwatch.Restart()
}
