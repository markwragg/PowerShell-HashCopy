# Compare-FileHash

## SYNOPSIS
Compares files from one location to another based on determining change via computed hash value.

## SYNTAX

### Path
```
Compare-FileHash -Path <String[]> -Destination <String> [-Algorithm <String>] [-Exclude <String[]>] [-Recurse]
 [-Mirror] [-IncludeEqual] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### LiteralPath
```
Compare-FileHash -LiteralPath <String[]> -Destination <String> [-Algorithm <String>] [-Exclude <String[]>]
 [-Recurse] [-Mirror] [-IncludeEqual] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
The Compare-FileHash cmdlet uses the Get-FileHash cmdlet to compute the hash value of one or more files and then returns a
result for each file that is new or changed in the specified source path compared to the destination path.
If you use the
-Recurse parameter the cmdlet will compare a full directory tree.

The purpose of this cmdlet is to compare specific file changes between two paths in situations where you cannot rely on the modified
date of the files to determine if a file has changed.
This can occur in situations where file modified dates have been changed, such
as when cloning a set of files from a source control system.

Given the same parameters, Compare-FileHash returns exactly the files that Copy-FileHash would copy (and, with -Mirror,
remove), so it can be used to preview a copy.

To avoid unnecessary hashing, a file is only hashed when its destination file exists and is the same size.
A source file whose
destination file does not exist is new, and one whose destination file is a different size has changed, without either being hashed.

The Destination folder cannot be the same as a Source folder or, when -Recurse is used, inside one, as this would copy
the Destination into itself.

Each result is a System.IO.FileInfo object for the source file (or, for a Removed file, the destination file), so it can be
used in the same way as the output of Get-ChildItem, for example piped to Copy-Item.
Each also has the following properties
added, of which Status, Reason and RelativePath are displayed by default:

Status          : New, Changed, Removed (only with -Mirror) or Unchanged (only with -IncludeEqual).
Reason          : NotInDestination (New), SizeDiffers or HashDiffers (Changed), NotInSource (Removed), or empty (Unchanged).
RelativePath    : The path of the file relative to the destination folder.
SourcePath      : The full path of the source file, or empty for a Removed file.
DestinationPath : The full path of the destination file (which does not exist for a New file).
SourceHash      : The source file hash, if the files were hashed.
Files are only hashed when they are the same size.
DestinationHash : The destination file hash, if the files were hashed.

## EXAMPLES

### EXAMPLE 1
```
Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse
```

Compares the files between the two trees and returns any that are new or have different contents in the source.

### EXAMPLE 2
```
Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse -Mirror | Where-Object Status -eq 'Removed'
```

Returns the files that Copy-FileHash -Mirror would remove from the destination.

### EXAMPLE 3
```
Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse | Format-List Name, Status, Reason, SourcePath, DestinationPath, SourceHash, DestinationHash
```

Shows the full detail of each comparison result.

## PARAMETERS

### -Path
The path to the source file/s or folder/s to compare.

```yaml
Type: String[]
Parameter Sets: Path
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName, ByValue)
Accept wildcard characters: False
```

### -LiteralPath
The literal path to the source file/s or folder/s to compare.
Unlike the Path parameter, the value of
LiteralPath is used exactly as it is typed.
No characters are interpreted as wildcards.

```yaml
Type: String[]
Parameter Sets: LiteralPath
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Destination
The Destination folder to compare to -Path or -LiteralPath.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Algorithm
Specifies the cryptographic hash function to use for computing the hash value of the contents of the specified file.
A cryptographic
hash function includes the property that it is not possible to find two distinct inputs that generate the same hash values.
Hash
functions are commonly used with digital signatures and for data integrity.
The acceptable values for this parameter are:

SHA1 | SHA256 | SHA384 | SHA512 | MD5

If no value is specified, or if the parameter is omitted, the default value is SHA256.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: SHA256
Accept pipeline input: False
Accept wildcard characters: False
```

### -Exclude
Exclude one or more files from being compared.

```yaml
Type: String[]
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Recurse
Indicates that this cmdlet performs a recursive comparison.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -Mirror
Also returns a result with a Status of Removed for each file in the Destination path that does not correspond to a file in
any of the Source paths: the files that Copy-FileHash -Mirror would remove.
As with Copy-FileHash -Mirror, a Destination file
that corresponds to an excluded Source file is not returned.
Folders that Copy-FileHash -Mirror -Recurse
would remove are not returned, as results are files only.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -IncludeEqual
Also returns a result with a Status of Unchanged for each source file whose destination file is identical.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -ProgressAction
{{Fill ProgressAction Description}}

```yaml
Type: ActionPreference
Parameter Sets: (All)
Aliases: proga

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable.
For more information, see about_CommonParameters (http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

### System.IO.FileInfo
## NOTES

## RELATED LINKS
