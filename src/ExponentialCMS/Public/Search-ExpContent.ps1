# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later

function Search-ExpContent {
    <#
    .SYNOPSIS
    Searches the content of an Exponential site.

    .DESCRIPTION
    Reads GET /search?q=... with the site's search engine and writes the hits, best first, page by page until the
    result ends or -First hits were written. -IncludeTotalCount writes the number of all hits first.

    .PARAMETER Query
    The words to search for.

    .PARAMETER Class
    Only content of these class identifiers (article, folder ...).

    .PARAMETER ParentLocationId
    Only content below this location (default: the root of the siteaccess).

    .PARAMETER PageSize
    Hits per request (default: the server's, at most its MaxLimit).

    .PARAMETER Language
    The translation to read (eng-GB); default: the connection's, else the languages of the siteaccess.

    .PARAMETER ImageAlias
    The image aliases image fields list (default: the site's rest.ini ImageAliases[]).

    .PARAMETER Connection
    The connection to read from (from Connect-ExpSite -PassThru); default: the default connection.

    .EXAMPLE
    Search-ExpContent fitness -First 5

    .EXAMPLE
    Search-ExpContent 'annual report' -Class file -ParentLocationId 43 | Select-Object Name, Url

    .EXAMPLE
    Search-ExpContent fitness -IncludeTotalCount -First 0

    Only the number of hits.

    .OUTPUTS
    ExponentialCMS.Client.Content

    .LINK
    Get-ExpChildren
    #>
    [CmdletBinding(SupportsPaging = $true)]
    [OutputType('ExponentialCMS.Client.Content')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true)]
        [ValidateNotNullOrEmpty()]
        [Alias('q')]
        [string] $Query,

        [string[]] $Class,

        [long] $ParentLocationId,

        [ValidateRange(1, 1000)]
        [int] $PageSize,

        [string] $Language,

        [string[]] $ImageAlias,

        [psobject] $Connection
    )

    begin {
        $active = Get-ExpActiveConnection -Cmdlet $PSCmdlet -Connection $Connection
        $arguments = @{
            Language         = $(if ($Language) { $Language } else { $null })
            ImageAliases     = $(if ($ImageAlias) { $ImageAlias -join ',' } else { $null })
            Classes          = $(if ($Class) { $Class -join ',' } else { $null })
            ParentLocationId = $(if ($PSBoundParameters.ContainsKey('ParentLocationId')) { $ParentLocationId } else { $null })
            PageSize         = $(if ($PSBoundParameters.ContainsKey('PageSize')) { $PageSize } else { $null })
        }
    }

    process {
        $arguments.Query = $Query
        Invoke-ExpPagedList -Cmdlet $PSCmdlet -Client $active.Client -Operation Search -Arguments $arguments -Target $Query
    }
}
