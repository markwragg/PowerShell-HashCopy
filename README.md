# PowerShell-HashCopy

[<img src="hashcopy-logo.png" align="right" width="100">](https://www.powershellgallery.com/packages/HashCopy)

[![Build Status](https://github.com/markwragg/PowerShell-HashCopy/actions/workflows/build.yml/badge.svg)](https://github.com/markwragg/PowerShell-HashCopy/actions/workflows/build.yml)
![coverage](https://img.shields.io/badge/coverage-96%25-brightgreen.svg)
[![PowerShell Gallery Version](https://img.shields.io/powershellgallery/v/hashcopy?label=PS%20Gallery)](https://www.powershellgallery.com/packages/hashcopy)
[![PowerShell Gallery Downloads](https://img.shields.io/powershellgallery/dt/hashcopy?color=D3D3D3)](https://www.powershellgallery.com/packages/hashcopy)

This PowerShell module contains cmdlets for copying and comparing specific files between two paths, where those files have been determined to have changed via a computed hash value.

This is useful if you need to sync specific file changes from one directory to another but cannot trust the modified date of the files to determine which files have been modified (for example, if the source files has been cloned from a source control system and as a result the modified dates had changed).

You should of course be confident that if there is a difference between two files, it is the copy you have specified as being in the source `-Path` that you want to use to overwrite the copy in the `-Destination` path. New files (files that exist in the source path but not in the destination) will also be copied across, including any directories in their paths that may be missing in the destination folder.

You can synchronise an entire directory tree by using the `-Recurse` parameter.

This module is cross-platform and works anywhere PowerShell runs, including Windows, Linux, and macOS (via PowerShell 7+ / PowerShell Core).

# Installation

The module is published in the PSGallery, so if you have PowerShell 5 or newer can be installed by running:

```powershell
Install-Module HashCopy -Scope CurrentUser
```

## Cmdlets

A full list of cmdlets in this module is provided below for reference. Use `Get-Help <cmdlet name>` with these to learn more about their usage.

Cmdlet           | Description
-----------------| -------------------------------------------------------------------------------------------------------
Copy-FileHash    | Copies any files between two directory paths that are new or have changed based on computed hash value.
Compare-FileHash | Compares files from one location to another based on determining change via computed hash value.


## Usage

### Copy-FileHash

You can use the `Copy-FileHash` cmdlet to sync a single path by providing it with `-Path` and `-Destination` parameters:

```powershell
Copy-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files
```
This compares each file in the source directory with the file of the same name in the destination directory, and copies any that are new or changed from the source path to the destination path.

A file is new if it doesn't exist in the destination. A file has changed if the two copies are different sizes or, when they are the same size, if their hashes (computed via the `Get-FileHash` cmdlet) differ. Files are only hashed when they are the same size, which saves a lot of time for large files that have changed.

As this module is cross-platform, the same cmdlet works identically on Linux or macOS using native paths:

```powershell
Copy-FileHash -Path /home/user/Some/Files -Destination /mnt/backup/Some/Other/Files
```

You can include all the sub-folders of the source `-Path` by adding `-Recurse`:

```powershell
Copy-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse
```

You can specify a `-LiteralPath` instead of a Path if you want to avoid wildcard characters from being interpreted as such:

```powershell
Copy-FileHash -LiteralPath C:\Some\Files -Destination D:\Some\Other\Files -Recurse
```

With `-Path` you can use wildcards to copy only some files or folders. The folder structure below the wildcard is kept in the destination, as with `Copy-Item`. For example, this copies `C:\Some\Files\App1\logs\today.log` to `D:\Logs\App1\logs\today.log`:

```powershell
Copy-FileHash -Path C:\Some\Files\*\logs -Destination D:\Logs -Recurse
```

You can copy from more than one source path into the same destination, either as an array or via the pipeline:

```powershell
Copy-FileHash -Path C:\Some\Files, C:\Some\More\Files -Destination D:\Some\Other\Files -Recurse

'C:\Some\Files', 'C:\Some\More\Files' | Copy-FileHash -Destination D:\Some\Other\Files -Recurse
```

You can skip files by name with `-Exclude`, which accepts one or more wildcard patterns:

```powershell
Copy-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse -Exclude '*.tmp', 'thumbs.db'
```

You can remove files from the Destination path that are not in the Source path by adding `-Mirror`:

```powershell
Copy-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Mirror
```

With more than one source path, a destination file is only removed if it isn't in any of them. Files matching `-Exclude` are not copied, but a destination file that matches an excluded source file is kept. If a source path can't be fully listed (for example, a subfolder you don't have access to), `-Mirror` stops with an error rather than removing the destination files it couldn't see.

With `-Recurse`, `-Mirror` also removes any folders from the Destination path that are left empty and are not in the Source path.

As `-Mirror` deletes files, it's a good idea to check what it would do first, either by adding `-WhatIf` or with `Compare-FileHash -Mirror` (see below). Note that `-WhatIf` won't list folders that would only become empty once files are removed, as no files are actually removed.

You can check that each file was copied correctly by adding `-Verify`, which compares the hash of each copied file with the source file and reports any that don't match as an error:

```powershell
Copy-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse -Verify
```

You can have the destination file objects returned by adding `-PassThru`:

```powershell
Copy-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse -PassThru
```

You can Force the overwrite of read-only files in the Destination path by adding `-Force`:

```powershell
Copy-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Force
```

You can specify the algorithm that `Get-FileHash` uses to create the Hash by using `-Algorithm`:

```powershell
Copy-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Algorithm MD5
```
Valid `-Algorithm` values are: SHA1 | SHA256 | SHA384 | SHA512 | MD5.

The Destination path can't be the same as a Source folder or, with `-Recurse`, inside one, as that would copy the Destination into itself.

While it runs, `Copy-FileHash` shows a progress bar with the number of files processed and the file currently being compared. You can hide it by setting `$ProgressPreference = 'SilentlyContinue'`.

### Compare-FileHash

If you'd like to check which files will be copied from a source path before actually using `Copy-FileHash`, you can use `Compare-FileHash`. Given the same parameters, it performs the same comparison as `Copy-FileHash` and returns the file object of each source file that would be copied, displayed like this:

```
Status  Reason           RelativePath
------  ------           ------------
New     NotInDestination Sub\newfile.txt
Changed SizeDiffers      somefile.txt
Changed HashDiffers      otherfile.txt
```

These are the same file objects that `Get-ChildItem` returns, so you can use them in the same way (for example, pipe them to `Copy-Item`), with `Status`, `Reason`, `RelativePath`, `SourcePath`, `DestinationPath`, `SourceHash` and `DestinationHash` properties added. To see the full detail, use for example `Format-List Name, Status, Reason, SourcePath, DestinationPath, SourceHash, DestinationHash`, or use `Format-Table -View children` for a standard file listing. The hashes are only populated when the files were hashed, which only happens when both exist and are the same size.

Check which files would be copied from one single directory to another:

```powershell
Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files
```
Check which files would be copied between one directory tree and another (including all sub-directories):

```powershell
Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse
```

As with `Copy-FileHash` you can use `-LiteralPath` instead of `-Path` to have paths interpreted literally.

Use `-Mirror` to also return the files that `Copy-FileHash -Mirror` would remove from the destination (with a `Status` of `Removed`). Folders that `Copy-FileHash -Mirror -Recurse` would remove aren't listed, as the results are files only:

```powershell
Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse -Mirror
```

Use `-IncludeEqual` to also return files that are unchanged (with a `Status` of `Unchanged`):

```powershell
Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse -IncludeEqual
```

`Compare-FileHash` accepts the same `-Path` wildcards, multiple source paths, `-Exclude` and `-Algorithm` as `Copy-FileHash`, refuses the same Destination paths, and shows the same progress bar.

The same cmdlets work on Linux or macOS, for example comparing two directories on macOS:

```powershell
Compare-FileHash -Path /Users/me/Some/Files -Destination /Volumes/Backup/Some/Other/Files -Recurse
```
