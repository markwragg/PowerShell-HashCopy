$PSVersion = $PSVersionTable.PSVersion.Major

Describe "Get-FileChangeStatus PS$PSVersion" {

    BeforeAll {
        . $PSScriptRoot/../HashCopy/Private/Get-FileChangeStatus.ps1

        $Source = Join-Path $TestDrive 'Source'
        $Dest = Join-Path $TestDrive 'Dest'
        New-Item -ItemType Directory $Source, $Dest -Force | Out-Null

        #The real command is captured before it is mocked and then invoked directly by the mock. Pester also intercepts the
        #module-qualified name, so calling Microsoft.PowerShell.Utility\Get-FileHash from within the mock would recurse into it.
        $RealGetFileHash = Get-Command -Name Get-FileHash -CommandType Cmdlet, Function
    }

    BeforeEach {
        #Calls through to the real Get-FileHash, so that results are genuine while calls can still be counted.
        Mock Get-FileHash { & $RealGetFileHash @PesterBoundParameters }
    }

    It 'Returns New without hashing when the destination file does not exist' {
        $SourceFile = New-Item (Join-Path $Source 'new.txt') -Value 'content' -Force

        (Get-FileChangeStatus -SourceFile $SourceFile -DestFile (Join-Path $Dest 'new.txt') -Algorithm SHA256).Status | Should -Be 'New'
        Should -Invoke Get-FileHash -Times 0 -Exactly
    }

    It 'Returns Changed without hashing when the files are different sizes' {
        $SourceFile = New-Item (Join-Path $Source 'size.txt') -Value 'longer content' -Force
        $DestFile = New-Item (Join-Path $Dest 'size.txt') -Value 'short' -Force

        (Get-FileChangeStatus -SourceFile $SourceFile -DestFile $DestFile.FullName -Algorithm SHA256).Status | Should -Be 'Changed'
        Should -Invoke Get-FileHash -Times 0 -Exactly
    }

    It 'Returns Changed after hashing both files when they are the same size but different content' {
        $SourceFile = New-Item (Join-Path $Source 'samesize.txt') -Value 'newcontent' -Force
        $DestFile = New-Item (Join-Path $Dest 'samesize.txt') -Value 'oldcontent' -Force

        (Get-FileChangeStatus -SourceFile $SourceFile -DestFile $DestFile.FullName -Algorithm SHA256).Status | Should -Be 'Changed'
        Should -Invoke Get-FileHash -Times 2 -Exactly
    }

    It 'Returns Unchanged after hashing both files when they are identical' {
        $SourceFile = New-Item (Join-Path $Source 'same.txt') -Value 'content' -Force
        $DestFile = New-Item (Join-Path $Dest 'same.txt') -Value 'content' -Force

        (Get-FileChangeStatus -SourceFile $SourceFile -DestFile $DestFile.FullName -Algorithm SHA256).Status | Should -Be 'Unchanged'
        Should -Invoke Get-FileHash -Times 2 -Exactly
    }

    It 'Returns Unchanged for two empty files' {
        $SourceFile = New-Item (Join-Path $Source 'empty.txt') -Force
        $DestFile = New-Item (Join-Path $Dest 'empty.txt') -Force

        (Get-FileChangeStatus -SourceFile $SourceFile -DestFile $DestFile.FullName -Algorithm SHA256).Status | Should -Be 'Unchanged'
    }

    It 'Passes the requested algorithm to Get-FileHash' {
        $SourceFile = New-Item (Join-Path $Source 'algo.txt') -Value 'content' -Force
        $DestFile = New-Item (Join-Path $Dest 'algo.txt') -Value 'content' -Force

        Get-FileChangeStatus -SourceFile $SourceFile -DestFile $DestFile.FullName -Algorithm SHA512 | Out-Null
        Should -Invoke Get-FileHash -Times 2 -Exactly -ParameterFilter { $Algorithm -eq 'SHA512' }
    }

    It 'Handles a hidden destination file' -Skip:($PSVersionTable.PSEdition -eq 'Core' -and -not $IsWindows) {
        $SourceFile = New-Item (Join-Path $Source 'hidden.txt') -Value 'content' -Force
        $DestFile = New-Item (Join-Path $Dest 'hidden.txt') -Value 'content' -Force
        $DestFile.Attributes = $DestFile.Attributes -bor [System.IO.FileAttributes]::Hidden

        (Get-FileChangeStatus -SourceFile $SourceFile -DestFile $DestFile.FullName -Algorithm SHA256).Status | Should -Be 'Unchanged'
    }

    It 'Hashes files with [ ] characters in their names when they are the same size' {
        $SourcePath = Join-Path $Source 'name[1].txt'
        $DestPath = Join-Path $Dest 'name[1].txt'
        Set-Content -LiteralPath $SourcePath -Value 'content' -NoNewline
        Set-Content -LiteralPath $DestPath -Value 'CONTENT' -NoNewline

        (Get-FileChangeStatus -SourceFile (Get-Item -LiteralPath $SourcePath) -DestFile $DestPath -Algorithm SHA256).Status | Should -Be 'Changed'
        Should -Invoke Get-FileHash -Times 2 -Exactly
    }

    Context 'Reason and hashes' {

        It 'Returns Reason <Reason> for a <Name> file, with hashes only when hashed' -ForEach @(
            @{ Name = 'new'; SourceValue = 'abc'; DestValue = $null; Reason = 'NotInDestination'; Hashed = $false }
            @{ Name = 'resized'; SourceValue = 'abcd'; DestValue = 'abc'; Reason = 'SizeDiffers'; Hashed = $false }
            @{ Name = 'samesize'; SourceValue = 'abc'; DestValue = 'xyz'; Reason = 'HashDiffers'; Hashed = $true }
            @{ Name = 'unchanged'; SourceValue = 'abc'; DestValue = 'abc'; Reason = $null; Hashed = $true }
        ) {
            $SourcePath = Join-Path $Source "reason-$Name.txt"
            $DestPath = Join-Path $Dest "reason-$Name.txt"
            Set-Content -LiteralPath $SourcePath -Value $SourceValue -NoNewline
            if ($null -ne $DestValue) { Set-Content -LiteralPath $DestPath -Value $DestValue -NoNewline }

            $Result = Get-FileChangeStatus -SourceFile (Get-Item -LiteralPath $SourcePath) -DestFile $DestPath -Algorithm SHA256

            $Result.Reason | Should -Be $Reason

            if ($Hashed) {
                $Result.SourceHash | Should -Be (Get-FileHash -LiteralPath $SourcePath).Hash
                $Result.DestinationHash | Should -Be (Get-FileHash -LiteralPath $DestPath).Hash
            }
            else {
                $Result.SourceHash | Should -BeNullOrEmpty
                $Result.DestinationHash | Should -BeNullOrEmpty
            }
        }
    }
}
