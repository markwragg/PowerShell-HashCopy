$PSVersion = $PSVersionTable.PSVersion.Major

Describe "Write-FileProgress PS$PSVersion" {

    BeforeAll {
        . $PSScriptRoot/../HashCopy/Private/Write-FileProgress.ps1
    }

    BeforeEach {
        Mock Write-Progress {}
        $ProgressParams = @{
            Activity = 'Copy-FileHash'
            Source   = 'C:\Source'
            Count    = 4
            File     = 'C:\Source\file.txt'
        }
    }

    It 'Writes progress for the first file' {
        $Stopwatch = [System.Diagnostics.Stopwatch]::StartNew()

        Write-FileProgress @ProgressParams -Index 0 -Stopwatch $Stopwatch

        Should -Invoke Write-Progress -Times 1 -Exactly -ParameterFilter {
            $Id -eq 1 -and $Activity -eq 'Copy-FileHash' -and $Status -eq 'File 1 of 4 in C:\Source' -and
            $CurrentOperation -eq 'C:\Source\file.txt' -and $PercentComplete -eq 0
        }
    }

    It 'Does not write progress again within 250ms' {
        $Stopwatch = [System.Diagnostics.Stopwatch]::StartNew()

        Write-FileProgress @ProgressParams -Index 0 -Stopwatch $Stopwatch
        Write-FileProgress @ProgressParams -Index 1 -Stopwatch $Stopwatch
        Write-FileProgress @ProgressParams -Index 2 -Stopwatch $Stopwatch

        Should -Invoke Write-Progress -Times 1 -Exactly
    }

    It 'Writes progress again once 250ms has passed, with the percentage complete' {
        $Stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        Write-FileProgress @ProgressParams -Index 0 -Stopwatch $Stopwatch

        Start-Sleep -Milliseconds 300
        Write-FileProgress @ProgressParams -Index 2 -Stopwatch $Stopwatch

        Should -Invoke Write-Progress -Times 2 -Exactly
        Should -Invoke Write-Progress -Times 1 -Exactly -ParameterFilter { $Status -eq 'File 3 of 4 in C:\Source' -and $PercentComplete -eq 50 }
    }

    It 'Restarts the stopwatch when it writes progress' {
        $Stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        Start-Sleep -Milliseconds 300

        Write-FileProgress @ProgressParams -Index 1 -Stopwatch $Stopwatch

        $Stopwatch.ElapsedMilliseconds | Should -BeLessThan 250
    }
}
