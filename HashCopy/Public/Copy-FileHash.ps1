function Copy-FileHash {
    <#
        .SYNOPSIS
            Copies files from one location to another based on determining change via computed hash value.

        .DESCRIPTION
            The Copy-FileHash cmdlet uses the Get-FileHash cmdlet to compute the hash value of one or more files and then copies any changed
            and new files to the specified destination path. If you use the -Recurse parameter the cmdlet will synchronise a full directory
            tree, preserving the structure and creating any missing directories in the destination path as required.

            The purpose of this cmdlet is to copy specific file changes between two paths in situations where you cannot rely on the modified
            date of the files to determine if a file has changed. This can occur in situations where file modified dates have been changed, such
            as when cloning a set of files from a source control system.

            To avoid unnecessary hashing, a file is only hashed when its destination file exists and is the same size. A source file whose
            destination file does not exist is new, and one whose destination file is a different size has changed, without either being hashed.

        .PARAMETER Path
            The path to the source file/s or folder/s to copy any new or changed files from.

        .PARAMETER LiteralPath
            The literal path to the source file/s or folder/s to copy any new or changed files from. Unlike the Path parameter, the value of
            LiteralPath is used exactly as it is typed. No characters are interpreted as wildcards.

        .PARAMETER Destination
            The Destination folder to compare to -Path and overwrite with any changed or new files from -Path. If the folder does not exist
            It will be created.

        .PARAMETER Algorithm
            Specifies the cryptographic hash function to use for computing the hash value of the contents of the specified file. A cryptographic
            hash function includes the property that it is not possible to find two distinct inputs that generate the same hash values. Hash
            functions are commonly used with digital signatures and for data integrity. The acceptable values for this parameter are:

            SHA1 | SHA256 | SHA384 | SHA512 | MD5

            If no value is specified, or if the parameter is omitted, the default value is SHA256.

        .PARAMETER Exclude
            Exclude one or more files from being copied.

        .PARAMETER PassThru
            Returns the output of the file copy as an object. By default, this cmdlet does not generate any output.

        .PARAMETER Recurse
            Indicates that this cmdlet performs a recursive copy.

        .PARAMETER Mirror
            Use to remove files from the Destination path that are no longer in any of the Source paths. When multiple Source paths
            are given (as an array or via the pipeline) a Destination file is only removed if it does not correspond to a file in any
            of them. Removal happens once all Source paths have been processed. Files matching -Exclude are never copied, but a
            Destination file that corresponds to an excluded Source file is kept.

        .PARAMETER Force
            Indicates that this cmdlet will copy items that cannot otherwise be changed, such as copying over a read-only file or alias.

        .EXAMPLE
            Copy-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse

            Compares the files between the two trees and replaces in the destination any where they have different contents as determined
            via hash value comparison.
    #>
    [cmdletbinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName, ParameterSetName = 'Path')]
        [ValidateScript( { if (Test-Path -Path $_) { $True } Else { Throw '-Path must be a valid path.' } })]
        [string[]]
        $Path,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName, ParameterSetName = 'LiteralPath')]
        [ValidateScript( { if (Test-Path -LiteralPath $_) { $True } Else { Throw '-LiteralPath must be a valid path.' } })]
        [string[]]
        $LiteralPath,

        [Parameter(Mandatory)]
        [ValidateScript( { if (Test-Path -Path $_ -PathType Container -IsValid) { $True } Else { Throw '-Destination must be a valid path.' } })]
        [string]
        $Destination,

        [ValidateSet('SHA1', 'SHA256', 'SHA384', 'SHA512', 'MD5')]
        [string]
        $Algorithm = 'SHA256',

        [string[]]
        $Exclude,

        [switch]
        $PassThru,

        [switch]
        $Recurse,

        [switch]
        $Mirror,

        [switch]
        $Force
    )
    begin {
        try {
            #Everything below operates on already-resolved, concrete paths, so -LiteralPath is used
            #throughout to prevent characters such as [ ] in those paths being misread as wildcards.
            if (-Not (Test-Path -LiteralPath $Destination)) {
                New-Item -Path $Destination -ItemType Container | Out-Null
                Write-Warning "$Destination did not exist and has been created as a folder path."
            }

            #ProviderPath (rather than Path) gives the underlying filesystem path even if a PSDrive was specified,
            #so that it matches the form of the FullName paths returned by Get-ChildItem (relied upon by -Mirror).
            $Destination = Join-Path ((Resolve-Path -LiteralPath $Destination).ProviderPath) -ChildPath '/'
        }
        catch {
            throw $_
        }

        #For -Mirror, every destination path that corresponds to a source file is recorded here across all process
        #block calls, so that removal can happen once in the end block with knowledge of every source path (including
        #those supplied one at a time via the pipeline).
        $PathComparer = if ($IsLinux) { [StringComparer]::Ordinal } else { [StringComparer]::OrdinalIgnoreCase }
        $MirrorKeep = New-Object -TypeName 'System.Collections.Generic.HashSet[string]' -ArgumentList $PathComparer
    }
    process {
        #With -Mirror, an incomplete listing of the source (e.g. an access denied subfolder) would cause the
        #corresponding destination files to be removed, so any enumeration error is made terminating.
        $ListErrorAction = if ($Mirror) { 'Stop' } else { $ErrorActionPreference }

        #Path/LiteralPath are resolved here rather than in begin, since Mandatory pipeline-bound
        #parameters are not yet populated when begin runs.
        $IsLiteral = $PSBoundParameters.ContainsKey('LiteralPath')
        $InputPaths = if ($IsLiteral) { $LiteralPath } else { $Path }

        foreach ($InputPath in $InputPaths) {
            try {
                $SourcePath = if ($IsLiteral) {
                    (Resolve-Path -LiteralPath $InputPath).ProviderPath
                }
                else {
                    (Resolve-Path -Path $InputPath).ProviderPath
                }

                #For a -Path containing wildcards, file paths are made relative to the folder before the first wildcard
                #rather than to each matched item, so that subfolder structure is preserved rather than flattened.
                $WildcardRoot = if (-not $IsLiteral) { Get-WildcardRoot -Path $InputPath }
            }
            catch {
                throw $_
            }

            foreach ($Source in $SourcePath) {
                $Root = if ($WildcardRoot) { $WildcardRoot } else { $Source }

                $AllSourceFiles = Get-ChildItem -LiteralPath $Source -Recurse:$Recurse -File -ErrorAction $ListErrorAction

                foreach ($SourceFile in $AllSourceFiles) {
                    $DestFile = Get-DestinationFilePath -File $SourceFile.FullName -Source $Root -Destination $Destination

                    if ($Mirror) {
                        [void]$MirrorKeep.Add([System.IO.Path]::GetFullPath($DestFile))
                    }

                    #Get-ChildItem's own -Exclude is filtered manually here rather than passed through, since combined
                    #with -LiteralPath it silently fails to filter anything on Windows PowerShell 5.1 (though it works
                    #correctly on PowerShell 7+) when -Recurse is not also specified.
                    if (Test-ExcludeMatch -Name $SourceFile.Name -Exclude $Exclude) {
                        continue
                    }

                    $Status = (Get-FileChangeStatus -SourceFile $SourceFile -DestFile $DestFile -Algorithm $Algorithm).Status

                    if ($Status -eq 'Unchanged') {
                        continue
                    }

                    if ($Status -eq 'New') {
                        #Only the parent folder is created up front, so that a failed or declined copy does not leave
                        #a placeholder file behind in the destination.
                        $DestDir = Split-Path -Parent $DestFile

                        if (-not (Test-Path -LiteralPath $DestDir) -and $PSCmdlet.ShouldProcess($DestDir, 'New-Item')) {
                            New-Item -Path $DestDir -ItemType Directory -Force | Out-Null
                        }
                    }

                    if ($PSCmdlet.ShouldProcess($SourceFile.FullName, 'Copy-Item')) {
                        Copy-Item -LiteralPath $SourceFile.FullName -Destination $DestFile -Force:$Force -PassThru:$PassThru
                    }
                }
            }
        }
    }
    end {
        if ($Mirror) {
            $DestFiles = (Get-ChildItem -LiteralPath $Destination -Recurse:$Recurse -File -ErrorAction Stop).FullName

            foreach ($DestFile in $DestFiles) {
                if (-not $MirrorKeep.Contains([System.IO.Path]::GetFullPath($DestFile))) {
                    if ($PSCmdlet.ShouldProcess($DestFile, 'Remove-Item')) {
                        Remove-Item -LiteralPath $DestFile
                    }
                }
            }
        }
    }
}
