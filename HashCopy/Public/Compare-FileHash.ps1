function Compare-FileHash {
    <#
        .SYNOPSIS
            Compares files from one location to another based on determining change via computed hash value.

        .DESCRIPTION
            The Compare-FileHash cmdlet uses the Get-FileHash cmdlet to compute the hash value of one or more files and then returns a
            result for each file that is new or changed in the specified source path compared to the destination path. If you use the
            -Recurse parameter the cmdlet will compare a full directory tree.

            The purpose of this cmdlet is to compare specific file changes between two paths in situations where you cannot rely on the modified
            date of the files to determine if a file has changed. This can occur in situations where file modified dates have been changed, such
            as when cloning a set of files from a source control system.

            Given the same parameters, Compare-FileHash returns exactly the files that Copy-FileHash would copy (and, with -Mirror,
            remove), so it can be used to preview a copy.

            To avoid unnecessary hashing, a file is only hashed when its destination file exists and is the same size. A source file whose
            destination file does not exist is new, and one whose destination file is a different size has changed, without either being hashed.

            Each result is a HashCopy.FileComparison object with the following properties:

            Status          : New, Changed, Removed (only with -Mirror) or Unchanged (only with -IncludeEqual).
            Reason          : NotInDestination (New), SizeDiffers or HashDiffers (Changed), NotInSource (Removed), or empty (Unchanged).
            RelativePath    : The path of the file relative to the destination folder.
            SourcePath      : The full path of the source file, or empty for a Removed file.
            DestinationPath : The full path of the destination file (which does not exist for a New file).
            SourceHash      : The source file hash, if the files were hashed. Files are only hashed when they are the same size.
            DestinationHash : The destination file hash, if the files were hashed.

        .PARAMETER Path
            The path to the source file/s or folder/s to compare.

        .PARAMETER LiteralPath
            The literal path to the source file/s or folder/s to compare. Unlike the Path parameter, the value of
            LiteralPath is used exactly as it is typed. No characters are interpreted as wildcards.

        .PARAMETER Destination
            The Destination folder to compare to -Path or -LiteralPath.

        .PARAMETER Algorithm
            Specifies the cryptographic hash function to use for computing the hash value of the contents of the specified file. A cryptographic
            hash function includes the property that it is not possible to find two distinct inputs that generate the same hash values. Hash
            functions are commonly used with digital signatures and for data integrity. The acceptable values for this parameter are:

            SHA1 | SHA256 | SHA384 | SHA512 | MD5

            If no value is specified, or if the parameter is omitted, the default value is SHA256.

        .PARAMETER Exclude
            Exclude one or more files from being compared.

        .PARAMETER Recurse
            Indicates that this cmdlet performs a recursive comparison.

        .PARAMETER Mirror
            Also returns a result with a Status of Removed for each file in the Destination path that does not correspond to a file in
            any of the Source paths: the files that Copy-FileHash -Mirror would remove. As with Copy-FileHash -Mirror, a Destination file
            that corresponds to an excluded Source file is not returned.

        .PARAMETER IncludeEqual
            Also returns a result with a Status of Unchanged for each source file whose destination file is identical.

        .EXAMPLE
            Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse

            Compares the files between the two trees and returns any that are new or have different contents in the source.

        .EXAMPLE
            Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse -Mirror | Where-Object Status -eq 'Removed'

            Returns the files that Copy-FileHash -Mirror would remove from the destination.

        .EXAMPLE
            Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files | Where-Object Status -ne 'Removed' | Get-Item -LiteralPath { $_.SourcePath }

            Returns the source files that are new or changed as file objects.
    #>
    [cmdletbinding()]
    [OutputType('HashCopy.FileComparison')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName, ParameterSetName = 'Path')]
        [ValidateScript( {if (Test-Path $_) {$True} Else { Throw '-Path must be a valid path.'} })]
        [String[]]
        $Path,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName, ParameterSetName = 'LiteralPath')]
        [ValidateScript( {if (Test-Path -LiteralPath $_) {$True} Else { Throw '-LiteralPath must be a valid path.'} })]
        [String[]]
        $LiteralPath,

        [Parameter(Mandatory)]
        [ValidateScript( {if (Test-Path $_ -PathType Container -IsValid) {$True} Else { Throw '-Destination must be a valid path.' } })]
        [String]
        $Destination,

        [ValidateSet('SHA1', 'SHA256', 'SHA384', 'SHA512', 'MD5')]
        [String]
        $Algorithm = 'SHA256',

        [string[]]
        $Exclude,

        [switch]
        $Recurse,

        [switch]
        $Mirror,

        [switch]
        $IncludeEqual
    )
    begin {
        try {
            #Everything below operates on already-resolved, concrete paths, so -LiteralPath is used
            #throughout to prevent characters such as [ ] in those paths being misread as wildcards.
            if (-Not (Test-Path -LiteralPath $Destination)) {
                throw "$Destination does not exist"
            }
            else {
                $Destination = Join-Path ((Resolve-Path -LiteralPath $Destination).ProviderPath) -ChildPath '/'
            }
        }
        catch {
            throw $_
        }

        $DestinationRoot = [System.IO.Path]::GetFullPath($Destination)

        #For -Mirror, every destination path that corresponds to a source file is recorded here across all process
        #block calls, so that Removed files can be determined once in the end block, as Copy-FileHash -Mirror does.
        $PathComparer = if ($IsLinux) { [StringComparer]::Ordinal } else { [StringComparer]::OrdinalIgnoreCase }
        $MirrorKeep = New-Object -TypeName 'System.Collections.Generic.HashSet[string]' -ArgumentList $PathComparer

        #Status, Reason and RelativePath are shown by default; the other properties are available via Select-Object or Format-List.
        $DefaultDisplay = New-Object -TypeName 'System.Management.Automation.PSPropertySet' -ArgumentList @(
            'DefaultDisplayPropertySet', [string[]]@('Status', 'Reason', 'RelativePath')
        )
        $StandardMembers = [System.Management.Automation.PSMemberInfo[]]@($DefaultDisplay)

        function Get-ComparisonResult {
            param($Status, $Reason, $SourcePath, $DestinationPath, $SourceHash, $DestinationHash)

            $Result = [pscustomobject]@{
                PSTypeName      = 'HashCopy.FileComparison'
                Status          = $Status
                Reason          = $Reason
                RelativePath    = $DestinationPath.Substring($DestinationRoot.Length).TrimStart('\', '/')
                SourcePath      = $SourcePath
                DestinationPath = $DestinationPath
                SourceHash      = $SourceHash
                DestinationHash = $DestinationHash
            }
            $Result | Add-Member -MemberType MemberSet -Name PSStandardMembers -Value $StandardMembers -PassThru
        }
    }
    process {
        #With -Mirror, an incomplete listing of the source (e.g. an access denied subfolder) would cause the
        #corresponding destination files to be wrongly reported as Removed, so any enumeration error is made terminating.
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
                    #GetFullPath normalizes any doubled separators, so that DestinationPath and RelativePath are clean.
                    $DestFile = [System.IO.Path]::GetFullPath(
                        (Get-DestinationFilePath -File $SourceFile.FullName -Source $Root -Destination $Destination)
                    )

                    if ($Mirror) {
                        [void]$MirrorKeep.Add($DestFile)
                    }

                    #Get-ChildItem's own -Exclude is filtered manually here rather than passed through, since combined
                    #with -LiteralPath it silently fails to filter anything on Windows PowerShell 5.1 (though it works
                    #correctly on PowerShell 7+) when -Recurse is not also specified.
                    if (Test-ExcludeMatch -Name $SourceFile.Name -Exclude $Exclude) {
                        continue
                    }

                    $Change = Get-FileChangeStatus -SourceFile $SourceFile -DestFile $DestFile -Algorithm $Algorithm

                    if ($Change.Status -ne 'Unchanged' -or $IncludeEqual) {
                        $ResultParams = @{
                            Status          = $Change.Status
                            Reason          = $Change.Reason
                            SourcePath      = $SourceFile.FullName
                            DestinationPath = $DestFile
                            SourceHash      = $Change.SourceHash
                            DestinationHash = $Change.DestinationHash
                        }
                        Get-ComparisonResult @ResultParams
                    }
                }
            }
        }
    }
    end {
        if ($Mirror) {
            $DestFiles = (Get-ChildItem -LiteralPath $Destination -Recurse:$Recurse -File -ErrorAction Stop).FullName

            foreach ($DestFile in $DestFiles) {
                $DestFile = [System.IO.Path]::GetFullPath($DestFile)

                if (-not $MirrorKeep.Contains($DestFile)) {
                    Write-Verbose "Removed file: $DestFile"
                    Get-ComparisonResult -Status 'Removed' -Reason 'NotInSource' -DestinationPath $DestFile
                }
            }
        }
    }
}
