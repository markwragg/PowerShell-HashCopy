# Change Log

## [1.4.0] - 2026-12-18

* [Feature] `Copy-FileHash` has a new `-Verify` switch. After each file is copied, the copied file is hashed and compared with the source file, and a mismatch is reported as a non-terminating `VerificationFailed` error. The source hash is reused if the files were already hashed for the comparison.
* [Feature] `Copy-FileHash -Mirror -Recurse` now also removes folders from the destination that are empty once files have been removed and that are not in any source. The destination folder itself is never removed.
* [Feature] `Copy-FileHash` and `Compare-FileHash` now show a progress bar while processing files.
* [Fix] `Copy-FileHash` and `Compare-FileHash` now refuse a destination that is the same as a source folder, or inside one being searched with `-Recurse`. Previously each run copied the destination into itself, nesting one level deeper every time.

## [1.3.0] - 2026-12-18

* [Feature] The file objects returned by `Compare-FileHash` now have properties saying why each file was returned: a `Status` (`New`, `Changed`, `Removed` or `Unchanged`), a `Reason` (`NotInDestination`, `SizeDiffers`, `HashDiffers` or `NotInSource`), `RelativePath`, `SourcePath`, `DestinationPath`, and `SourceHash` / `DestinationHash` when the files were hashed. They are still the same file objects as before, so existing scripts are unaffected, but they now display as a table of `Status`, `Reason` and `RelativePath` by default. Use `Format-Table -View children` for the previous file listing display.
* [Feature] `Compare-FileHash` has a new `-Mirror` switch that also returns the destination files that `Copy-FileHash -Mirror` would remove, with a `Status` of `Removed`.
* [Feature] `Compare-FileHash` has a new `-IncludeEqual` switch that also returns unchanged files, with a `Status` of `Unchanged`.
* [Feature] `Copy-FileHash` and `Compare-FileHash` now compare file sizes before hashing. A file whose destination is a different size is treated as changed without either file being hashed, and new files are no longer hashed at all. Files are only hashed when both exist and are the same size, which can greatly reduce the time taken for large files or trees.

## [1.2.0] - 2026-12-18

* [Breaking] `MACTripleDES` and `RIPEMD160` are no longer accepted by `-Algorithm`. `MACTripleDES` never worked with this module, because `Get-FileHash` uses a random key for it each time, so every file always appeared changed. `RIPEMD160` is not supported by `Get-FileHash` on PowerShell 7+. Use `SHA1`, `SHA256` (the default), `SHA384`, `SHA512` or `MD5`.
* [Fix] A `-Path` containing wildcards (e.g. `C:\Files\*` or `C:\Files\*\logs`) now preserves the folder structure beneath the wildcard in the destination, consistent with `Copy-Item`. Previously each matched item was treated as its own root, so subfolders were flattened into the destination and same-named files from different folders could overwrite each other. This applies to both `Copy-FileHash` and `Compare-FileHash`.
* [Fix] `Copy-FileHash -Mirror` no longer deletes every destination file (including the one it has just copied) when `-Path` is a single file.
* [Fix] `Copy-FileHash -Mirror` no longer deletes files copied from earlier sources when multiple source paths are piped in. Removal now happens once, after all sources have been processed, and only for destination files that correspond to no file in any source. As a result `-Mirror` now also accepts an array of source paths, rather than throwing.
* [Fix] `Copy-FileHash -Mirror` now stops with an error, rather than removing destination files, if the source cannot be fully listed (e.g. an access denied subfolder).
* [Fix] `Compare-FileHash` now uses `-LiteralPath` throughout, so files whose names contain `[` or `]` are no longer silently reported as unchanged.
* [Fix] A `$` in the `-Destination` path (e.g. `\\server\c$\` or a folder named `$_`) no longer corrupts the computed destination file paths.
* [Fix] `Copy-FileHash` no longer leaves a placeholder file in the destination when copying a new file fails or is declined at a `-Confirm` prompt.

## [1.1.0] - 2026-09-23

* [Fix] `Copy-FileHash` and `Compare-FileHash` now use `-LiteralPath` throughout when resolving and copying files, so paths containing characters such as `[` and `]` are no longer misinterpreted as wildcards ([#12](https://github.com/markwragg/PowerShell-HashCopy/issues/12)).
* [Fix] `Copy-FileHash` and `Compare-FileHash` now resolve their `-Path`/`-LiteralPath` parameter in the `process` block instead of `begin`, fixing an issue where pipeline-bound input was not yet available when the source path was resolved.

## [1.0.57] - 2023-07-02

* [Feature] `Compare-FileHash` now has the same `-Exclude` parameter that was added to `Copy-FileHash` for excluding one or more files from the comparison.

## [1.0.56] - 2023-06-28

* [Feature] `Copy-FileHash` now has an `-Exclude` parameter that can be used to exclude one or more files from being copied. Thanks [@shayki5](https://github.com/shayki5)!

## [1.0.55] - 2020-02-25

* [Feature] `Copy-FileHash` now has a `-Mirror` parameter that can be used to remove any files from the Destination folder that are not in the Source path ([#5](https://github.com/markwragg/PowerShell-HashCopy/issues/5)). This has had limited testing so use with caution, always check `-WhatIf` first.

## [1.0.54] - 2020-02-21

* [Feature] `Copy-FileHash` can now accept an array of file paths rather than just directory paths. Thanks [@Marc05](https://github.com/Marc05)!

## [1.0.53] - 2019-09-09

* Testing new deployment pipeline.
