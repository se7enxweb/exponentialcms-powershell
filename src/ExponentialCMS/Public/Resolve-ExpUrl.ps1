# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later

function Resolve-ExpUrl {
    <#
    .SYNOPSIS
    Finds the content an address of an Exponential site shows.

    .DESCRIPTION
    Takes a URL alias (/about/company) or a full address of the site (https://www.example.com/about/company?x=1) and
    reads the content at it with GET /resolve?path=... Of a full address only the path counts; when the connection is
    to a siteaccess in a path (https://www.example.com/eng), that prefix is taken off. Addresses can come from the
    pipeline, for example from a sitemap or a log.

    .PARAMETER Url
    The addresses or URL aliases to resolve.

    .PARAMETER Language
    The translation to read (eng-GB); default: the connection's, else the languages of the siteaccess.

    .PARAMETER ImageAlias
    The image aliases image fields list (default: the site's rest.ini ImageAliases[]).

    .PARAMETER Connection
    The connection to read from (from Connect-ExpSite -PassThru); default: the default connection.

    .EXAMPLE
    Resolve-ExpUrl /about/company

    .EXAMPLE
    Resolve-ExpUrl https://demo.exponential.earth/Fit-Healthy | Select-Object Id, Name, ClassIdentifier

    .EXAMPLE
    Get-Content urls.txt | Resolve-ExpUrl -ErrorAction SilentlyContinue -ErrorVariable missing
    $missing.TargetObject

    Resolves a list of addresses and keeps the ones that lead nowhere.

    .OUTPUTS
    ExponentialCMS.Client.Content

    .LINK
    Get-ExpContent
    #>
    [CmdletBinding()]
    [OutputType('ExponentialCMS.Client.Content')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Path', 'UrlAlias')]
        [string[]] $Url,

        [string] $Language,

        [string[]] $ImageAlias,

        [psobject] $Connection
    )

    begin {
        $active = Get-ExpActiveConnection -Cmdlet $PSCmdlet -Connection $Connection
        $lang = $(if ($Language) { $Language } else { $null })
        $aliases = $(if ($ImageAlias) { $ImageAlias -join ',' } else { $null })
        $prefix = ([Uri]$active.Url).AbsolutePath.TrimEnd('/')
        if ($prefix -match '/api/content/v1$') {
            $prefix = $prefix.Substring(0, $prefix.Length - '/api/content/v1'.Length)
        }
    }

    process {
        foreach ($address in $Url) {
            $path = $address
            $absolute = $null
            if ([Uri]::TryCreate($address, [UriKind]::Absolute, [ref]$absolute) -and ($absolute.Scheme -eq 'http' -or $absolute.Scheme -eq 'https')) {
                $path = [Uri]::UnescapeDataString($absolute.AbsolutePath)
            }
            else {
                $path = ($path -split '[?#]', 2)[0]
            }
            if (-not $path.StartsWith('/')) {
                $path = '/' + $path
            }
            if ($prefix -and ($path -eq $prefix -or $path.StartsWith($prefix + '/'))) {
                $path = $path.Substring($prefix.Length)
                if (-not $path) {
                    $path = '/'
                }
            }
            try {
                Wait-ExpTask -Task $active.Client.ResolvePathAsync($path, $lang, $aliases, [System.Threading.CancellationToken]::None)
            }
            catch {
                Write-ExpError -Cmdlet $PSCmdlet -ErrorRecord $_ -Target $address
            }
        }
    }
}
