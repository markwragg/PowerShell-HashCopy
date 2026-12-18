function Compare-FileHash {
    <#
        .SYNOPSIS
            Compares files from one location to another based on determining change via computed hash value.

        .DESCRIPTION
            The Compare-FileHash cmdlet uses the Get-FileHash cmdlet to compute the hash value of one or more files and then returns any changed
            and new files from the specified source path. If you use the -Recurse parameter the cmdlet will synchronise a full directory
            tree, preserving the structure and creating any missing directories in the destination path as required.

            The purpose of this cmdlet is to compare specific file changes between two paths in situations where you cannot rely on the modified
            date of the files to determine if a file has changed. This can occur in situations where file modified dates have been changed, such
            as when cloning a set of files from a source control system.

        .PARAMETER Path
            The path to the source file/s or folder/s to copy any new or changed files from.

        .PARAMETER LiteralPath
            The literal path to the source file/s or folder/s to copy any new or changed files from. Unlike the Path parameter, the value of
            LiteralPath is used exactly as it is typed. No characters are interpreted as wildcards.

        .PARAMETER Destination
            The Destination folder to compare to -Path or -LiteralPath and return any changed or new files.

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

        .EXAMPLE
            Compare-FileHash -Path C:\Some\Files -Destination D:\Some\Other\Files -Recurse

            Compares the files between the two trees and returns any where they have different contents as determined via hash value comparison.
    #>
    [cmdletbinding()]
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
        $Recurse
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
    }
    process {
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

                #Get-ChildItem's own -Exclude is filtered manually here rather than passed through, since combined
                #with -LiteralPath it silently fails to filter anything on Windows PowerShell 5.1 (though it works
                #correctly on PowerShell 7+) when -Recurse is not also specified.
                $SourceFiles = (Get-ChildItem -LiteralPath $Source -Recurse:$Recurse -File |
                        Where-Object { -not (Test-ExcludeMatch -Name $_.Name -Exclude $Exclude) }).FullName

                foreach ($SourceFile in $SourceFiles) {
                    $DestFile = Get-DestinationFilePath -File $SourceFile -Source $Root -Destination $Destination
                    $SourceHash = (Get-FileHash -LiteralPath $SourceFile -Algorithm $Algorithm).hash

                    if (Test-Path -LiteralPath $DestFile) {
                        $DestHash = (Get-FileHash -LiteralPath $DestFile -Algorithm $Algorithm).hash
                    }
                    else {
                        Write-Verbose "New file: $SourceFile"
                        $DestHash = $null
                    }

                    if ($SourceHash -ne $DestHash) {
                        Get-ChildItem -LiteralPath $SourceFile
                    }
                }
            }
        }
    }
}