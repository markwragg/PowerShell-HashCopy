$PSVersion = $PSVersionTable.PSVersion.Major

Describe "Copy-FileHash PS$PSVersion" {

    BeforeAll {
        . $PSScriptRoot/../HashCopy/Public/Copy-FileHash.ps1
        . $PSScriptRoot/../HashCopy/Private/Get-DestinationFilePath.ps1
        . $PSScriptRoot/../HashCopy/Private/Test-ExcludeMatch.ps1
        . $PSScriptRoot/../HashCopy/Private/Get-WildcardRoot.ps1
        . $PSScriptRoot/../HashCopy/Private/Get-FileChangeStatus.ps1
    }

    $CopyParams1 = @{
        Path        = '/TempSource'
        Destination = '/TempDest/'
        Recurse     = $true
    }
    $CopyParams2 = @{
        Path        = '/TempSource/Temp2/Temp3/'
        Destination = '/TempDest'
        Recurse     = $true
    }
    $CopyParams3 = @{
        Path        = '/TempSource/'
        Destination = '/TempDest/Temp2/Temp3'
        Recurse     = $true
    }

    Context "Copy-FileHash -Path <Path> -Destination <Destination> -Recurse:<Recurse>" -ForEach ($CopyParams1, $CopyParams2, $CopyParams3) {

        BeforeAll {
            $Path = Join-Path $TestDrive $Path
            $Destination = Join-Path $TestDrive $Destination

            New-Item -ItemType Directory $Path -Force
            New-Item -ItemType Directory $Destination -Force
        }

        Context 'New file to copy and existing file to modify' {

            BeforeAll {
                New-Item (Join-Path $Path 'somenewfile.txt')
                'newcontent' | Out-File (Join-Path $Path 'someoriginalfile.txt')
                'oldcontent' | Out-File (Join-Path $Destination 'someoriginalfile.txt')

                $Result = Copy-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse
            }

            It 'Copy-FileHash should return null' {
                $Result | Should -Be $Null
            }
            It 'Should copy somenewfile.txt to destination' {
                (Join-Path $Destination 'somenewfile.txt') | Should -Exist
            }
            It 'Should update someoriginalfile.txt with newcontent' {
                Get-Content (Join-Path $Destination 'someoriginalfile.txt') | Should -Be 'newcontent'
            }
        }

        Context 'New file in subdirectory with existing file in root' {

            BeforeAll {
                New-Item -ItemType Directory (Join-Path $Path '/Somesubdir')
                New-Item  (Join-Path $Path '/Somesubdir/someoriginalfile.txt')
                'oldcontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
            }

            It 'Copy-FileHash should return null' {
                Copy-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be $Null
            }
            It 'Should copy new someorginalfile.txt to subfolder destination' {
                    (Join-Path $Destination '/Somesubdir/someoriginalfile.txt') | Should -Exist
            }
            It 'Should not change existing someoriginalfile.txt in root' {
                    (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'oldcontent'
            }
        }

        Context 'New file in subdirectory two levels deep' {

            BeforeAll {
                New-Item -ItemType Directory (Join-Path $Path '/Somedir')
                New-Item -ItemType Directory (Join-Path $Path '/Somedir/Someotherdir')
                New-Item  (Join-Path $Path '/Somedir/Someotherdir/someoriginalfile.txt')
                'oldcontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
            }

            It 'Copy-FileHash should return null' {
                Copy-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be $Null
            }
            It 'Should copy new someoriginalfile.txt to sub-subfolder destination' {
                    (Join-Path $Destination '/Somedir/Someotherdir/someoriginalfile.txt') | Should -Exist
            }
            It 'Should not change existing someoriginalfile.txt in root' {
                    (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'oldcontent'
            }
        }

        Context 'No file changes needed with a single file' {

            BeforeAll {
                'onecontent' | Out-File (Join-Path $Path '/someoriginalfile.txt')
                'onecontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
            }

            It 'Copy-FileHash should return null"' {
                Copy-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be $Null
            }
            It 'The pre-existing destination file "someoriginalfile.txt" should still contain "onecontent"' {
                    (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'onecontent'
            }
        }

        Context 'No file changes needed with multiple files' {

            BeforeAll {
                'onecontent' | Out-File (Join-Path $Path '/someoriginalfile.txt')
                'onecontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
                'twocontent' | Out-File (Join-Path $Path '/someotherfile.txt')
                'twocontent' | Out-File (Join-Path $Destination '/someotherfile.txt')
            }

            It 'Copy-FileHash should return null"' {
                Copy-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be $Null
            }
            It 'The pre-existing destination file "someoriginalfile.txt" should still contain "onecontent"' {
                    (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'onecontent'
            }
            It 'The pre-existing destination file "someotherfile.txt" should still contain "twocontent"' {
                    (Join-Path $Destination '/someotherfile.txt') | Should -FileContentMatchExactly 'twocontent'
            }
        }

        Context 'Destination folder empty' {

            BeforeAll {
                'oldcontent' | Out-File (Join-Path $Path '/someoriginalfile.txt')
            }

            It 'The destination folder should be empty before performing a copy' {
                Get-ChildItem (Join-Path $Destination '/') | Should -Be $null
            }
            It 'Copy-FileHash should return null' {
                Copy-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be $Null
            }
            It 'The destination folder should now contain someoriginalfile.txt containing "oldcontent"' {
                    (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'oldcontent'
            }
        }

        Context 'Source folder empty' {

            BeforeAll {
                'oldcontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
            }

            It 'The source folder should be empty before performing a copy' {
                Get-ChildItem (Join-Path $Path '/') | Should -Be $null
            }
            It 'Copy-FileHash should return null' {
                Copy-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be $Null
            }
            It 'The destination folder should now contain someoriginalfile.txt containing "oldcontent"' {
                    (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'oldcontent'
            }
        }

        Context 'Using -Mirror removes files from destination that are not in source' {

            BeforeAll {
                New-Item (Join-Path $Path '/somenewfile.txt')
                'newcontent' | Out-File (Join-Path $Path '/someoriginalfile.txt')
                'oldcontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
                'existingfi' | Out-File (Join-Path $Destination '/someexistingfile.txt')
            }

            It 'Copy-FileHash should return null' {
                Copy-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse -Mirror | Should -Be $Null
            }
            It 'Should copy somenewfile.txt to destination' {
                    (Join-Path $Destination '/somenewfile.txt') | Should -Exist
            }
            It 'Should update someoriginalfile.txt with newcontent' {
                    (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'newcontent'
            }
            It 'Should remove someexistingfile.txt from the destination' {
                    (Join-Path $Destination '/someexistingfile.txt') | Should -Not -Exist
            }
        }
    }

    $CopyLiteralParams = @{
        LiteralPath = '/LiteralTempSource'
        Destination = '/LiteralTempDest'
        Recurse     = $true
    }

    Context "Copy-FileHash -LiteralPath $LiteralPath -Destination $Destination -Recurse:$Recurse" -ForEach $CopyLiteralParams {

        BeforeAll {
            $LiteralPath = Join-Path $TestDrive $LiteralPath
            $Destination = Join-Path $TestDrive $Destination

            New-Item -ItemType Directory $LiteralPath
            New-Item -ItemType Directory $Destination
        }

        Context 'New file to copy and existing file to modify' {

            BeforeAll {
                New-Item (Join-Path $LiteralPath '/somenewfile.txt')
                'newcontent' | Out-File (Join-Path $LiteralPath '/someoriginalfile.txt')
                'oldcontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
            }

            It 'Copy-FileHash should return null' {
                Copy-FileHash -LiteralPath $LiteralPath -Destination $Destination -Recurse:$Recurse | Should -Be $Null
            }
            It 'Should copy somenewfile.txt to destination' {
                (Join-Path $Destination '/somenewfile.txt') | Should -Exist
            }
            It 'Should update someoriginalfile.txt with newcontent' {
                (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'newcontent'
            }
        }

        Context 'Using -Mirror removes files from destination that are not in source' {

            BeforeAll {
                New-Item (Join-Path $LiteralPath '/somenewfile.txt')
                'newcontent' | Out-File (Join-Path $LiteralPath '/someoriginalfile.txt')
                'oldcontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
                'existingfi' | Out-File (Join-Path $Destination '/someexistingfile.txt')
            }

            It 'Copy-FileHash should return null' {
                Copy-FileHash -LiteralPath $LiteralPath -Destination $Destination -Recurse:$Recurse -Mirror | Should -Be $Null
            }
            It 'Should copy somenewfile.txt to destination' {
                (Join-Path $Destination '/somenewfile.txt') | Should -Exist
            }
            It 'Should update someoriginalfile.txt with newcontent' {
                (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'newcontent'
            }
            It 'Should remove someexistingfile.txt from the destination' {
                (Join-Path $Destination '/someexistingfile.txt') | Should -Not -Exist
            }
        }
    }

    Context 'Copy-FileHash with Invalid -Path input' {

        It 'Copy-FileHash should throw "-Path must be a valid path." for a missing path' {
            { Copy-FileHash -Path (Join-Path $TestDrive '/temp/fake/path/not/exist') -Destination $TestDrive } | Should -Throw
        }
        It 'Copy-FileHash should throw "-Path must be a valid path." for an invalid path' {
            { Copy-FileHash -Path 'z:|invalid<path' -Destination $TestDrive } | Should -Throw
        }
    }

    Context 'Copy-FileHash with Invalid -LiteralPath input' {

        It 'Copy-FileHash should throw "-LiteralPath must be a valid path." for a missing path' {
            { Copy-FileHash -LiteralPath 'C:/temp/fake/path/not/exist' -Destination $TestDrive } | Should -Throw
        }
        It 'Copy-FileHash should throw "-LiteralPath must be a valid path." for an invalid path' {
            { Copy-FileHash -LiteralPath 'z:|invalid<path' -Destination $TestDrive } | Should -Throw
        }
    }

    Context 'Copy-FileHash with Invalid -Destination input' {

        It 'Copy-FileHash should throw "-Destination must be a valid path." for an invalid path' {
            { Copy-FileHash -Path 'TestDrive:/' -Destination 'z:|invalid<path' } | Should -Throw "Cannot validate argument on parameter 'Destination'. -Destination must be a valid path."
        }
    }

    Context 'Copy-FileHash with a -Destination that does not yet exist' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/NewDestSource'
            $Destination = Join-Path $TestDrive '/NewDestDest'

            New-Item -ItemType Directory $Path
            New-Item (Join-Path $Path '/somefile.txt') -Value 'content'
        }

        It 'Should warn that the destination did not exist and has been created' {
            Copy-FileHash -Path $Path -Destination $Destination -WarningVariable Warnings -WarningAction SilentlyContinue
            $Warnings | Should -Match 'did not exist and has been created as a folder path'
        }
        It 'Should create the destination folder' {
            $Destination | Should -Exist
        }
        It 'Should copy somefile.txt to the newly created destination' {
            (Join-Path $Destination '/somefile.txt') | Should -Exist
        }
    }

    Context 'Copy-FileHash -PassThru' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/PassThruSource'
            $Destination = Join-Path $TestDrive '/PassThruDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            New-Item (Join-Path $Path '/somefile.txt') -Value 'content'
        }

        It 'Should return the copied file when -PassThru is used' {
            $Result = Copy-FileHash -Path $Path -Destination $Destination -PassThru
            $Result.Name | Should -Be 'somefile.txt'
        }
    }

    Context 'Copy-FileHash -Exclude' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/ExcludeSource'
            $Destination = Join-Path $TestDrive '/ExcludeDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            New-Item (Join-Path $Path '/keepme.txt') -Value 'content'
            New-Item (Join-Path $Path '/excludeme.txt') -Value 'content'

            Copy-FileHash -Path $Path -Destination $Destination -Exclude 'excludeme.txt'
        }

        It 'Should copy the non-excluded file' {
            (Join-Path $Destination '/keepme.txt') | Should -Exist
        }
        It 'Should not copy the excluded file' {
            (Join-Path $Destination '/excludeme.txt') | Should -Not -Exist
        }
    }

    Context 'Copy-FileHash -Algorithm' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/AlgorithmSource'
            $Destination = Join-Path $TestDrive '/AlgorithmDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            'content' | Out-File (Join-Path $Path '/somefile.txt')
        }

        It 'Should copy files when using a non-default -Algorithm' {
            Copy-FileHash -Path $Path -Destination $Destination -Algorithm SHA512
            (Join-Path $Destination '/somefile.txt') | Should -Exist
        }
    }

    Context 'Copy-FileHash accepts -Path via the pipeline' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/PipelineSource'
            $Destination = Join-Path $TestDrive '/PipelineDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            New-Item (Join-Path $Path '/somefile.txt') -Value 'content'
        }

        It 'Should copy the file when -Path is supplied via the pipeline' {
            $Path | Copy-FileHash -Destination $Destination
            (Join-Path $Destination '/somefile.txt') | Should -Exist
        }
    }

    Context 'Copy-FileHash -WhatIf' {

        BeforeAll {
            $CopyWhatIfParams = @{
                Path        = Join-Path $TestDrive '/TempSource'
                Destination = Join-Path $TestDrive '/TempDest'
                Recurse     = $true
                WhatIf      = $true
            }

            New-Item -ItemType Directory $CopyWhatIfParams.Path
            New-Item -ItemType Directory $CopyWhatIfParams.Destination

            New-Item (Join-Path $CopyWhatIfParams.Path '/somenewfile.txt')
        }

        It 'Should not throw when using -WhatIf and a destination file does not exist' {
            { Copy-FileHash @CopyWhatIfParams } | Should -Not -Throw
        }
    }

    Context 'Copy-FileHash -Mirror with a single file as -Path' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/MirrorFileSource'
            $Destination = Join-Path $TestDrive '/MirrorFileDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            New-Item (Join-Path $Path '/somefile.txt') -Value 'content'
            New-Item (Join-Path $Destination '/strayfile.txt') -Value 'stray'

            Copy-FileHash -Path (Join-Path $Path '/somefile.txt') -Destination $Destination -Mirror
        }

        It 'Should keep the file that was just copied' {
            (Join-Path $Destination '/somefile.txt') | Should -FileContentMatchExactly 'content'
        }
        It 'Should remove a destination file that is not the source file' {
            (Join-Path $Destination '/strayfile.txt') | Should -Not -Exist
        }
    }

    Context 'Copy-FileHash -Mirror with multiple source paths as <Name>' -ForEach @(
        @{ Name = 'an array'; UsePipeline = $false }
        @{ Name = 'pipeline input'; UsePipeline = $true }
    ) {

        BeforeAll {
            $Root = Join-Path $TestDrive "/MirrorMulti$UsePipeline"
            $Source1 = Join-Path $Root '/Source1'
            $Source2 = Join-Path $Root '/Source2'
            $Destination = Join-Path $Root '/Dest'

            New-Item -ItemType Directory $Source1, $Source2, $Destination
            New-Item (Join-Path $Source1 '/one.txt') -Value '1'
            New-Item (Join-Path $Source2 '/two.txt') -Value '2'
            New-Item (Join-Path $Destination '/strayfile.txt') -Value 'stray'

            if ($UsePipeline) {
                $Source1, $Source2 | Copy-FileHash -Destination $Destination -Mirror
            }
            else {
                Copy-FileHash -Path $Source1, $Source2 -Destination $Destination -Mirror
            }
        }

        It 'Should keep the file copied from the first source' {
            (Join-Path $Destination '/one.txt') | Should -Exist
        }
        It 'Should keep the file copied from the second source' {
            (Join-Path $Destination '/two.txt') | Should -Exist
        }
        It 'Should remove a destination file that is in neither source' {
            (Join-Path $Destination '/strayfile.txt') | Should -Not -Exist
        }
    }

    Context 'Copy-FileHash -Mirror with -Exclude' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/MirrorExcludeSource'
            $Destination = Join-Path $TestDrive '/MirrorExcludeDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            New-Item (Join-Path $Path '/excludeme.txt') -Value 'new'
            New-Item (Join-Path $Destination '/excludeme.txt') -Value 'old'

            Copy-FileHash -Path $Path -Destination $Destination -Exclude 'excludeme.txt' -Mirror
        }

        It 'Should neither update nor remove a destination file that corresponds to an excluded source file' {
            (Join-Path $Destination '/excludeme.txt') | Should -FileContentMatchExactly 'old'
        }
    }

    Context 'Copy-FileHash -Mirror with a PSDrive -Destination' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/MirrorDriveSource'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory (Join-Path $TestDrive '/MirrorDriveDest')
            New-Item (Join-Path $Path '/somefile.txt') -Value 'content'

            Copy-FileHash -Path $Path -Destination 'TestDrive:/MirrorDriveDest' -Mirror
        }

        It 'Should not remove the file that was just copied' {
            (Join-Path $TestDrive '/MirrorDriveDest/somefile.txt') | Should -Exist
        }
    }

    Context 'Copy-FileHash when the copy of a new file fails' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/FailedCopySource'
            $Destination = Join-Path $TestDrive '/FailedCopyDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            New-Item (Join-Path $Path '/Subdir/somefile.txt') -Value 'content' -Force

            Mock Copy-Item { throw 'Simulated copy failure' }

            { Copy-FileHash -Path $Path -Destination $Destination -Recurse } | Should -Throw 'Simulated copy failure'
        }

        It 'Should not leave a placeholder file in the destination' {
            (Join-Path $Destination '/Subdir/somefile.txt') | Should -Not -Exist
        }
        It 'Should still create the missing destination folder' {
            (Join-Path $Destination '/Subdir') | Should -Exist
        }
    }

    Context 'Copy-FileHash with a new empty source file' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/EmptyFileSource'
            $Destination = Join-Path $TestDrive '/EmptyFileDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            New-Item (Join-Path $Path '/emptyfile.txt')
        }

        It 'Should copy the empty file and return it when -PassThru is used' {
            $Result = Copy-FileHash -Path $Path -Destination $Destination -PassThru
            $Result.Name | Should -Be 'emptyfile.txt'
            (Get-Item (Join-Path $Destination '/emptyfile.txt')).Length | Should -Be 0
        }
    }

    Context 'Copy-FileHash -WhatIf with a new file in a missing subfolder' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/WhatIfSubdirSource'
            $Destination = Join-Path $TestDrive '/WhatIfSubdirDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            New-Item (Join-Path $Path '/Subdir/somefile.txt') -Value 'content' -Force

            Copy-FileHash -Path $Path -Destination $Destination -Recurse -WhatIf
        }

        It 'Should not create the destination subfolder' {
            (Join-Path $Destination '/Subdir') | Should -Not -Exist
        }
    }

    Context 'Copy-FileHash with a wildcard -Path' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/WildcardSource'

            New-Item (Join-Path $Path '/top.txt') -Value 'top' -Force
            New-Item (Join-Path $Path '/top.log') -Value 'log' -Force
            New-Item (Join-Path $Path '/Sub/x.txt') -Value 'x' -Force
            New-Item (Join-Path $Path '/A/logs/same.txt') -Value 'a' -Force
            New-Item (Join-Path $Path '/B/logs/same.txt') -Value 'b' -Force
        }

        It 'Should preserve subfolder structure beneath a trailing wildcard with -Recurse' {
            $Destination = Join-Path $TestDrive '/WildcardDest1'
            Copy-FileHash -Path (Join-Path $Path '*') -Destination $Destination -Recurse -WarningAction SilentlyContinue

            (Join-Path $Destination '/top.txt') | Should -Exist
            (Join-Path $Destination '/Sub/x.txt') | Should -Exist
            (Join-Path $Destination '/x.txt') | Should -Not -Exist
        }
        It 'Should keep same-named files from different matched folders apart when the wildcard is mid-path' {
            $Destination = Join-Path $TestDrive '/WildcardDest2'
            Copy-FileHash -Path (Join-Path $Path '*/logs') -Destination $Destination -WarningAction SilentlyContinue

            (Join-Path $Destination '/A/logs/same.txt') | Should -FileContentMatchExactly 'a'
            (Join-Path $Destination '/B/logs/same.txt') | Should -FileContentMatchExactly 'b'
            (Join-Path $Destination '/same.txt') | Should -Not -Exist
        }
        It 'Should copy only the matching files to the root of the destination for a file wildcard' {
            $Destination = Join-Path $TestDrive '/WildcardDest3'
            Copy-FileHash -Path (Join-Path $Path '*.txt') -Destination $Destination -WarningAction SilentlyContinue

            (Get-ChildItem $Destination -Recurse -File).Name | Should -Be 'top.txt'
        }
        It 'Should not remove files copied into subfolders when used with -Mirror' {
            $Destination = Join-Path $TestDrive '/WildcardDest4'
            New-Item (Join-Path $Destination '/stray.txt') -Value 'stray' -Force

            Copy-FileHash -Path (Join-Path $Path '*') -Destination $Destination -Recurse -Mirror

            (Join-Path $Destination '/Sub/x.txt') | Should -Exist
            (Join-Path $Destination '/A/logs/same.txt') | Should -Exist
            (Join-Path $Destination '/stray.txt') | Should -Not -Exist
        }
    }

    Context 'Copy-FileHash -Algorithm with an algorithm that is no longer supported' {

        It 'Should reject <_>' -ForEach 'MACTripleDES', 'RIPEMD160' {
            { Copy-FileHash -Path $TestDrive -Destination $TestDrive -Algorithm $_ } |
                Should -Throw "Cannot validate argument on parameter 'Algorithm'*"
        }
    }

    Context 'Copy-FileHash only hashes files that are the same size' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/SizeCheckSource'
            $Destination = Join-Path $TestDrive '/SizeCheckDest'

            New-Item (Join-Path $Path '/newfile.txt') -Value 'new' -Force
            New-Item (Join-Path $Path '/resized.txt') -Value 'longer content' -Force
            New-Item (Join-Path $Destination '/resized.txt') -Value 'short' -Force

            #Calls through to the real Get-FileHash, so that results are genuine while calls can still be counted. The real
            #command is captured first because Pester also intercepts the module-qualified name, so calling
            #Microsoft.PowerShell.Utility\Get-FileHash from within the mock would recurse into the mock.
            $RealGetFileHash = Get-Command -Name Get-FileHash -CommandType Cmdlet, Function
            Mock Get-FileHash { & $RealGetFileHash @PesterBoundParameters }

            Copy-FileHash -Path $Path -Destination $Destination
        }

        It 'Should copy a new file' {
            (Join-Path $Destination '/newfile.txt') | Should -FileContentMatchExactly 'new'
        }
        It 'Should copy a file whose destination is a different size' {
            (Join-Path $Destination '/resized.txt') | Should -FileContentMatchExactly 'longer content'
        }
        It 'Should not hash either file' {
            Should -Invoke Get-FileHash -Times 0 -Exactly
        }
    }
}
