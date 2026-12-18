$PSVersion = $PSVersionTable.PSVersion.Major

Describe "Compare-FileHash PS$PSVersion" {

    BeforeAll {
        . $PSScriptRoot/../HashCopy/Public/Compare-FileHash.ps1
        . $PSScriptRoot/../HashCopy/Private/Get-DestinationFilePath.ps1
        . $PSScriptRoot/../HashCopy/Private/Test-ExcludeMatch.ps1
        . $PSScriptRoot/../HashCopy/Private/Get-WildcardRoot.ps1
        . $PSScriptRoot/../HashCopy/Private/Get-FileChangeStatus.ps1
        . $PSScriptRoot/../HashCopy/Private/Assert-DestinationNotInSource.ps1
        . $PSScriptRoot/../HashCopy/Private/Write-FileProgress.ps1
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

    Context "Compare-FileHash -Path <Path> -Destination <Destination> -Recurse:<Recurse>" -ForEach ($CopyParams1, $CopyParams2, $CopyParams3) {

        BeforeAll {
            $Path = Join-Path $TestDrive $Path
            $Destination = Join-Path $TestDrive $Destination

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
        }

        Context 'New file to copy and existing file to modify' {

            BeforeAll {
                New-Item (Join-Path $Path '/somenewfile.txt')
                'newcontent' | Out-File (Join-Path $Path '/someoriginalfile.txt')
                'oldcontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
            }

            It 'Compare-FileHash should return two files' {
                Compare-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be @((Join-Path $Path '/somenewfile.txt'), (Join-Path $Path '/someoriginalfile.txt'))
            }
            It 'Should not copy somenewfile.txt to destination' {
                    (Join-Path $Destination '/somenewfile.txt') | Should -Not -Exist
            }
            It 'Should not update someoriginalfile.txt with newcontent' {
                    (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'oldcontent'
            }
        }

        Context 'New file in subdirectory with existing file in root' {

            BeforeAll {
                New-Item -ItemType Directory (Join-Path $Path '/Somesubdir')
                New-Item  (Join-Path $Path '/Somesubdir/someoriginalfile.txt')
                'oldcontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
            }

            It 'Compare-FileHash should return one file' {
                Compare-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be (Join-Path $Path '/Somesubdir/someoriginalfile.txt')
            }
            It 'Should not copy new someorginalfile.txt to subfolder destination' {
                    (Join-Path $Destination '/Somesubdir/someoriginalfile.txt') | Should -Not -Exist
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

            It 'Compare-FileHash should return one file' {
                Compare-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be (Join-Path $Path '/Somedir/Someotherdir/someoriginalfile.txt')
            }
            It 'Should not copy new someoriginalfile.txt to sub-subfolder destination' {
                    (Join-Path $Destination '/Somedir/Someotherdir/someoriginalfile.txt') | Should -Not -Exist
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

            It 'Compare-FileHash should return null"' {
                Compare-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be $Null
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

            It 'Compare-FileHash should return null"' {
                Compare-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be $Null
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
            It 'Compare-FileHash should return one file' {
                Compare-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be (Join-Path $Path '/someoriginalfile.txt')
            }
            It 'The destination folder should not contain someoriginalfile.txt' {
                    (Join-Path $Destination '/someoriginalfile.txt') | Should -Not -Exist
            }
        }

        Context 'Source folder empty' {

            BeforeAll {
                'oldcontent' | Out-File (Join-Path $Destination '/someoriginalfile.txt')
            }

            It 'The source folder should be empty before performing a copy' {
                Get-ChildItem (Join-Path $Path '/') | Should -Be $null
            }
            It 'Compare-FileHash should return null' {
                Compare-FileHash -Path $Path -Destination $Destination -Recurse:$Recurse | Should -Be $Null
            }
            It 'The destination folder should now contain someoriginalfile.txt containing "oldcontent"' {
                    (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'oldcontent'
            }
        }
    }

    $CopyLiteralParams = @{
        LiteralPath = '/LiteralTempSource'
        Destination = '/LiteralTempDest'
        Recurse     = $true
    }

    Context "Compare-FileHash -LiteralPath $LiteralPath -Destination $Destination -Recurse:$Recurse" -ForEach $CopyLiteralParams {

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

            It 'Compare-FileHash should return two files' {
                Compare-FileHash -LiteralPath $LiteralPath -Destination $Destination | Should -Be @((Join-Path $LiteralPath '/somenewfile.txt'), (Join-Path $LiteralPath '/someoriginalfile.txt'))
            }
            It 'Should not copy somenewfile.txt to destination' {
                (Join-Path $Destination '/somenewfile.txt') | Should -Not -Exist
            }
            It 'Should not update someoriginalfile.txt with newcontent' {
                (Join-Path $Destination '/someoriginalfile.txt') | Should -FileContentMatchExactly 'oldcontent'
            }
        }
    }

    Context 'Compare-FileHash with Invalid -Path input' {

        It 'Compare-FileHash should throw "-Path must be a valid path." for a missing path' {
            { Compare-FileHash -Path 'TestDrive:/fake/path/not/exist' -Destination 'TestDrive:/' } | Should -Throw
        }
        It 'Compare-FileHash should throw "-Path must be a valid path." for an invalid path' {
            { Compare-FileHash -Path 'z:|invalid<path' -Destination $TestDrive } | Should -Throw
        }
    }

    Context 'Compare-FileHash with Invalid -LiteralPath input' {

        It 'Compare-FileHash should throw "-LiteralPath must be a valid path." for a missing path' {
            { Compare-FileHash -LiteralPath 'TestDrive:/temp/fake/path/not/exist' -Destination $TestDrive } | Should -Throw
        }
        It 'Compare-FileHash should throw "-LiteralPath must be a valid path." for an invalid path' {
            { Compare-FileHash -LiteralPath 'z:|invalid<path' -Destination $TestDrive } | Should -Throw
        }
    }

    Context 'Compare-FileHash with Invalid -Destination input' {

        It 'Compare-FileHash should throw "-Destination must be a valid path." for an invalid path' {
            { Compare-FileHash -Path 'TestDrive:/' -Destination 'z:|invalid<path' } | Should -Throw "Cannot validate argument on parameter 'Destination'. -Destination must be a valid path."
        }
    }

    Context 'Compare-FileHash with a -Destination that does not exist' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/NewDestSource'
            $Destination = Join-Path $TestDrive '/NewDestDest'

            New-Item -ItemType Directory $Path
        }

        It 'Compare-FileHash should throw stating the destination does not exist' {
            { Compare-FileHash -Path $Path -Destination $Destination } | Should -Throw "$Destination does not exist"
        }
    }

    Context 'Compare-FileHash -Exclude' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/ExcludeSource'
            $Destination = Join-Path $TestDrive '/ExcludeDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            New-Item (Join-Path $Path '/keepme.txt')
            New-Item (Join-Path $Path '/excludeme.txt')
        }

        It 'Should return only the non-excluded file' {
            Compare-FileHash -Path $Path -Destination $Destination -Exclude 'excludeme.txt' |
                Should -Be (Join-Path $Path '/keepme.txt')
        }
    }

    Context 'Compare-FileHash -Algorithm' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/AlgorithmSource'
            $Destination = Join-Path $TestDrive '/AlgorithmDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            'content' | Out-File (Join-Path $Path '/somefile.txt')
        }

        It 'Should return the file when using a non-default -Algorithm' {
            Compare-FileHash -Path $Path -Destination $Destination -Algorithm SHA512 |
                Should -Be (Join-Path $Path '/somefile.txt')
        }
    }

    Context 'Compare-FileHash accepts -Path via the pipeline' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/PipelineSource'
            $Destination = Join-Path $TestDrive '/PipelineDest'

            New-Item -ItemType Directory $Path
            New-Item -ItemType Directory $Destination
            New-Item (Join-Path $Path '/somefile.txt')
        }

        It 'Should return the file when -Path is supplied via the pipeline' {
            $Path | Compare-FileHash -Destination $Destination | Should -Be (Join-Path $Path '/somefile.txt')
        }
    }

    Context 'Compare-FileHash with wildcard characters in file and folder names' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/Bracket[Source]'
            $Destination = Join-Path $TestDrive '/Bracket[Dest]'

            New-Item -ItemType Directory -Path $Path
            New-Item -ItemType Directory -Path $Destination
            Set-Content -LiteralPath (Join-Path $Path 'changed[1].txt') -Value 'new'
            Set-Content -LiteralPath (Join-Path $Destination 'changed[1].txt') -Value 'old'
            Set-Content -LiteralPath (Join-Path $Path 'same[1].txt') -Value 'same'
            Set-Content -LiteralPath (Join-Path $Destination 'same[1].txt') -Value 'same'
        }

        It 'Should return only the changed file' {
            $Result = Compare-FileHash -LiteralPath $Path -Destination $Destination
            $Result.Name | Should -Be 'changed[1].txt'
        }
        It 'Should accept a -LiteralPath containing [ ] characters' {
            { Compare-FileHash -LiteralPath $Path -Destination $Destination } | Should -Not -Throw
        }
    }

    Context 'Compare-FileHash with a wildcard -Path' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/WildcardSource'
            $Destination = Join-Path $TestDrive '/WildcardDest'

            New-Item (Join-Path $Path '/Sub/same.txt') -Value 'same' -Force
            New-Item (Join-Path $Path '/Sub/changed.txt') -Value 'new' -Force
            New-Item (Join-Path $Destination '/Sub/same.txt') -Value 'same' -Force
            New-Item (Join-Path $Destination '/Sub/changed.txt') -Value 'old' -Force
        }

        It 'Should compare files against the same subfolder in the destination and return only the changed file' {
            $Result = Compare-FileHash -Path (Join-Path $Path '*') -Destination $Destination -Recurse
            $Result.FullName | Should -Be (Join-Path $Path '/Sub/changed.txt')
        }
    }

    Context 'Compare-FileHash -Algorithm with an algorithm that is no longer supported' {

        It 'Should reject <_>' -ForEach 'MACTripleDES', 'RIPEMD160' {
            { Compare-FileHash -Path $TestDrive -Destination $TestDrive -Algorithm $_ } |
                Should -Throw "Cannot validate argument on parameter 'Algorithm'*"
        }
    }

    Context 'Compare-FileHash only hashes files that are the same size' {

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

            $Result = Compare-FileHash -Path $Path -Destination $Destination
        }

        It 'Should return both the new file and the file whose destination is a different size' {
            ($Result.Name | Sort-Object) | Should -Be @('newfile.txt', 'resized.txt')
        }
        It 'Should not hash either file' {
            Should -Invoke Get-FileHash -Times 0 -Exactly -Scope Context
        }
    }

    Context 'Compare-FileHash output objects' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/OutputSource'
            $Destination = Join-Path $TestDrive '/OutputDest'

            New-Item (Join-Path $Path '/Sub/new.txt') -Value 'new' -Force
            New-Item (Join-Path $Path '/resized.txt') -Value 'longer content' -Force
            New-Item (Join-Path $Destination '/resized.txt') -Value 'short' -Force
            New-Item (Join-Path $Path '/samesize.txt') -Value 'newcontent' -Force
            New-Item (Join-Path $Destination '/samesize.txt') -Value 'oldcontent' -Force
            New-Item (Join-Path $Path '/same.txt') -Value 'same' -Force
            New-Item (Join-Path $Destination '/same.txt') -Value 'same' -Force
            New-Item (Join-Path $Destination '/destonly.txt') -Value 'destonly' -Force

            $Result = Compare-FileHash -Path $Path -Destination $Destination -Recurse
            $New = $Result | Where-Object { $_.RelativePath -eq (Join-Path 'Sub' 'new.txt') }
            $Resized = $Result | Where-Object RelativePath -eq 'resized.txt'
            $SameSize = $Result | Where-Object RelativePath -eq 'samesize.txt'
        }

        It 'Should return one result per new or changed file only' {
            ($Result.RelativePath | Sort-Object) | Should -Be @('resized.txt', 'samesize.txt', (Join-Path 'Sub' 'new.txt'))
        }
        It 'Should return the source file objects, as Get-ChildItem does' {
            $Result | ForEach-Object {
                $_ | Should -BeOfType [System.IO.FileInfo]
                $_.FullName | Should -Be $_.SourcePath
                $_.PSPath | Should -Not -BeNullOrEmpty
            }
        }
        It 'Should return file objects that convert to a string as their full path, as in prior versions' {
            #On Windows PowerShell 5.1 a FileInfo converts to a string as the path it was created from, which for a file
            #from a folder enumeration is only its name.
            $Result | ForEach-Object { "$_" | Should -Be $_.FullName }
        }
        It 'Should insert the HashCopy.FileComparison type name, for the default display' {
            $Result | ForEach-Object { $_.PSObject.TypeNames[0] | Should -Be 'HashCopy.FileComparison' }
            $Result | ForEach-Object { $_.PSObject.TypeNames | Should -Contain 'System.IO.FileInfo' }
        }
        It 'Should report a new file with Status New and Reason NotInDestination' {
            $New.Status | Should -Be 'New'
            $New.Reason | Should -Be 'NotInDestination'
        }
        It 'Should report a file of a different size with Status Changed and Reason SizeDiffers' {
            $Resized.Status | Should -Be 'Changed'
            $Resized.Reason | Should -Be 'SizeDiffers'
        }
        It 'Should report a file of the same size with different content with Status Changed and Reason HashDiffers' {
            $SameSize.Status | Should -Be 'Changed'
            $SameSize.Reason | Should -Be 'HashDiffers'
        }
        It 'Should return the full source and destination paths' {
            $New.SourcePath | Should -Be (Join-Path $Path '/Sub/new.txt')
            $New.DestinationPath | Should -Be (Join-Path $Destination '/Sub/new.txt')
        }
        It 'Should return the hashes of files that were hashed' {
            $SameSize.SourceHash | Should -Be (Get-FileHash -LiteralPath (Join-Path $Path '/samesize.txt')).Hash
            $SameSize.DestinationHash | Should -Be (Get-FileHash -LiteralPath (Join-Path $Destination '/samesize.txt')).Hash
        }
        It 'Should not return hashes for files that were not hashed' {
            $New.SourceHash | Should -BeNullOrEmpty
            $Resized.SourceHash | Should -BeNullOrEmpty
            $Resized.DestinationHash | Should -BeNullOrEmpty
        }
        It 'Should not report destination-only files without -Mirror' {
            $Result.Status | Should -Not -Contain 'Removed'
        }
        It 'Should return clean relative and destination paths when -Path has no trailing separator' {
            $Result.RelativePath | ForEach-Object { $_ | Should -Not -Match '^[\\/]' }
            $Result.DestinationPath | ForEach-Object { $_ | Should -Not -Match '[\\/]{2}' }
        }
        It 'Should be possible to pipe the results to Copy-Item' {
            $CopyTarget = Join-Path $TestDrive '/OutputPipeTarget'
            New-Item -ItemType Directory $CopyTarget

            $Result | Copy-Item -Destination $CopyTarget

            (Get-ChildItem $CopyTarget).Name | Sort-Object | Should -Be @('new.txt', 'resized.txt', 'samesize.txt')
        }
    }

    Context 'Compare-FileHash -IncludeEqual' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/IncludeEqualSource'
            $Destination = Join-Path $TestDrive '/IncludeEqualDest'

            New-Item (Join-Path $Path '/same.txt') -Value 'same' -Force
            New-Item (Join-Path $Destination '/same.txt') -Value 'same' -Force
            New-Item (Join-Path $Path '/new.txt') -Value 'new' -Force

            $Result = Compare-FileHash -Path $Path -Destination $Destination -IncludeEqual
            $Same = $Result | Where-Object RelativePath -eq 'same.txt'
        }

        It 'Should also return unchanged files' {
            ($Result.RelativePath | Sort-Object) | Should -Be @('new.txt', 'same.txt')
        }
        It 'Should report an unchanged file with Status Unchanged, no Reason and matching hashes' {
            $Same.Status | Should -Be 'Unchanged'
            $Same.Reason | Should -BeNullOrEmpty
            $Same.SourceHash | Should -Not -BeNullOrEmpty
            $Same.SourceHash | Should -Be $Same.DestinationHash
        }
    }

    Context 'Compare-FileHash -Mirror' {

        BeforeAll {
            $Root = Join-Path $TestDrive '/CompareMirror'
            $Source1 = Join-Path $Root '/Source1'
            $Source2 = Join-Path $Root '/Source2'
            $Destination = Join-Path $Root '/Dest'

            New-Item (Join-Path $Source1 '/one.txt') -Value '1' -Force
            New-Item (Join-Path $Source2 '/Sub/two.txt') -Value '2' -Force
            New-Item (Join-Path $Source1 '/excludeme.txt') -Value 'new' -Force
            New-Item (Join-Path $Destination '/one.txt') -Value '1' -Force
            New-Item (Join-Path $Destination '/excludeme.txt') -Value 'old' -Force
            New-Item (Join-Path $Destination '/Sub/stray.txt') -Value 'stray' -Force

            $Result = $Source1, $Source2 | Compare-FileHash -Destination $Destination -Recurse -Mirror -Exclude 'excludeme.txt'
            $Removed = $Result | Where-Object Status -eq 'Removed'
        }

        It 'Should report only the destination file that is in no source as Removed' {
            $Removed.RelativePath | Should -Be (Join-Path 'Sub' 'stray.txt')
        }
        It 'Should give a Removed file Reason NotInSource, a DestinationPath and no SourcePath' {
            $Removed.Reason | Should -Be 'NotInSource'
            $Removed.DestinationPath | Should -Be (Join-Path $Destination '/Sub/stray.txt')
            $Removed.SourcePath | Should -BeNullOrEmpty
        }
        It 'Should return the destination file object for a Removed file' {
            $Removed | Should -BeOfType [System.IO.FileInfo]
            $Removed.FullName | Should -Be (Join-Path $Destination '/Sub/stray.txt')
            "$Removed" | Should -Be $Removed.FullName
        }
        It 'Should still report new files from every piped source' {
            ($Result | Where-Object Status -eq 'New').RelativePath | Should -Be (Join-Path 'Sub' 'two.txt')
        }
    }

    Context 'Compare-FileHash predicts what Copy-FileHash does' {

        BeforeAll {
            . $PSScriptRoot/../HashCopy/Public/Copy-FileHash.ps1

            $Path = Join-Path $TestDrive '/PredictSource'
            $Destination = Join-Path $TestDrive '/PredictDest'

            New-Item (Join-Path $Path '/new.txt') -Value 'new' -Force
            New-Item (Join-Path $Path '/Sub/changed.txt') -Value 'newcontent' -Force
            New-Item (Join-Path $Destination '/Sub/changed.txt') -Value 'oldcontent' -Force
            New-Item (Join-Path $Path '/same.txt') -Value 'same' -Force
            New-Item (Join-Path $Destination '/same.txt') -Value 'same' -Force
            New-Item (Join-Path $Destination '/stray.txt') -Value 'stray' -Force

            $Params = @{ Path = $Path; Destination = $Destination; Recurse = $true; Mirror = $true }

            $Predicted = Compare-FileHash @Params
            $Copied = Copy-FileHash @Params -PassThru
        }

        It 'Should predict the files that are copied' {
            ($Predicted | Where-Object Status -ne 'Removed').DestinationPath | Sort-Object |
                Should -Be ($Copied.FullName | Sort-Object)
        }
        It 'Should predict the files that are removed' {
            ($Predicted | Where-Object Status -eq 'Removed').DestinationPath | Should -Be (Join-Path $Destination '/stray.txt')
            (Join-Path $Destination '/stray.txt') | Should -Not -Exist
        }
        It 'Should report no differences once the copy is done' {
            Compare-FileHash @Params | Should -BeNullOrEmpty
        }
    }

    Context 'Compare-FileHash default display (via the module, so that HashCopy.Format.ps1xml is loaded)' {

        BeforeAll {
            Import-Module (Join-Path $PSScriptRoot '../HashCopy/HashCopy.psd1') -Force

            $Path = Join-Path $TestDrive '/DisplaySource'
            $Destination = Join-Path $TestDrive '/DisplayDest'

            New-Item (Join-Path $Path '/Sub/new.txt') -Value 'new' -Force
            New-Item -ItemType Directory $Destination -Force

            #Module-qualified, since the function is also dot-sourced into this scope by the BeforeAll above.
            $Result = HashCopy\Compare-FileHash -Path $Path -Destination $Destination -Recurse
            $Lines = ($Result | Out-String -Width 200) -split '\r?\n' | Where-Object { $_.Trim() }
        }

        AfterAll {
            Remove-Module HashCopy -ErrorAction SilentlyContinue
        }

        It 'Should define a view for HashCopy.FileComparison' {
            Get-FormatData -TypeName 'HashCopy.FileComparison' | Should -Not -BeNullOrEmpty
        }
        It 'Should display Status, Reason and RelativePath as a table by default' {
            $Lines[0] | Should -Match '^\s*Status\s+Reason\s+RelativePath\s*$'
            $Lines[2] | Should -Match ('^\s*New\s+NotInDestination\s+' + [regex]::Escape((Join-Path 'Sub' 'new.txt')) + '\s*$')
        }
        It 'Should still be possible to display the result as a standard file listing' {
            ($Result | Format-Table -View children | Out-String -Width 200) | Should -Match 'LastWriteTime'
        }
    }

    Context 'Compare-FileHash progress' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/ProgressSource'
            $Destination = Join-Path $TestDrive '/ProgressDest'
            New-Item (Join-Path $Path '/a.txt') -Value 'a' -Force
            New-Item -ItemType Directory $Destination -Force

            Mock Write-Progress {}

            Compare-FileHash -Path $Path -Destination $Destination | Out-Null
        }

        It 'Should write progress for the files being processed' {
            Should -Invoke Write-Progress -Scope Context -ParameterFilter { $Activity -eq 'Compare-FileHash' -and $Status -like 'File 1 of 1 in *' }
        }
        It 'Should complete the progress bar at the end' {
            Should -Invoke Write-Progress -Scope Context -Times 1 -Exactly -ParameterFilter { $Activity -eq 'Compare-FileHash' -and $Completed }
        }
    }

    Context 'Compare-FileHash with a destination inside the source' {

        BeforeAll {
            $Path = Join-Path $TestDrive '/GuardSource'
            New-Item (Join-Path $Path '/file.txt') -Value 'content' -Force
            New-Item -ItemType Directory (Join-Path $Path '/Backup') -Force
        }

        It 'Should throw with -Recurse, as Copy-FileHash does' {
            { Compare-FileHash -Path $Path -Destination (Join-Path $Path 'Backup') -Recurse } | Should -Throw '*is inside the source*'
        }
        It 'Should throw when the destination is the source' {
            { Compare-FileHash -Path $Path -Destination $Path } | Should -Throw '*is the same folder as the source*'
        }
    }
}
