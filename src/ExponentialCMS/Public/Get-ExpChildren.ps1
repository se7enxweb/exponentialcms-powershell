# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later

function Get-ExpChildren {
    <#
    .SYNOPSIS
    Gets the content below locations of an Exponential site, page by page as the pipeline reads it.

    .DESCRIPTION
    Reads GET /locations/{locationId}/children and follows the cursor of each page until the list ends or -First items
    were written, so it streams even large folders. Content can be piped in: its MainLocationId is the location, so
    'Get-ExpChildren 2 | Get-ExpChildren' lists the grandchildren of the top of the tree.

    .PARAMETER LocationId
    The location (node) ids whose content to list.

    .PARAMETER Class
    Only content of these class identifiers (article, folder ...).

    .PARAMETER Depth
    How deep to list (1 to 10; default 1: the children).

    .PARAMETER Sort
    What the list is sorted by; default: the sorting of the parent location.

    .PARAMETER Order
    Ascending or Descending (with -Sort).

    .PARAMETER PageSize
    Items per request (default: the server's, at most its MaxLimit).

    .PARAMETER Language
    The translation to read (eng-GB); default: the connection's, else the languages of the siteaccess.

    .PARAMETER ImageAlias
    The image aliases image fields list (default: the site's rest.ini ImageAliases[]).

    .PARAMETER Connection
    The connection to read from (from Connect-ExpSite -PassThru); default: the default connection.

    .EXAMPLE
    Get-ExpChildren 2

    The content directly below the top of the content tree.

    .EXAMPLE
    Get-ExpChildren 2 -Class article -Sort Published -Order Descending -First 10

    The ten newest articles.

    .EXAMPLE
    Get-ExpChildren 2 -Depth 3 | Group-Object ClassIdentifier | Sort-Object Count -Descending

    How much content of each class the top three levels hold.

    .EXAMPLE
    Get-ExpChildren 2 | Get-ExpChildren | Select-Object Name, Url

    .OUTPUTS
    ExponentialCMS.Client.Content

    .LINK
    Get-ExpLocation
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'The name the contract and the other clients use: it lists the children of a location.')]
    [CmdletBinding(SupportsPaging = $true)]
    [OutputType('ExponentialCMS.Client.Content')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('MainLocationId', 'NodeId')]
        [long[]] $LocationId,

        [string[]] $Class,

        [ValidateRange(1, 10)]
        [int] $Depth,

        [ValidateSet('Path', 'Published', 'Modified', 'Section', 'Depth', 'ClassIdentifier', 'ClassName', 'Priority', 'Name', 'NodeId')]
        [string] $Sort,

        [ValidateSet('Ascending', 'Descending')]
        [string] $Order,

        [ValidateRange(1, 1000)]
        [int] $PageSize,

        [string] $Language,

        [string[]] $ImageAlias,

        [psobject] $Connection
    )

    begin {
        $active = Get-ExpActiveConnection -Cmdlet $PSCmdlet -Connection $Connection
        $client = $active.Client
        $lang = $(if ($Language) { $Language } else { $null })
        $aliases = $(if ($ImageAlias) { $ImageAlias -join ',' } else { $null })
        $classes = $(if ($Class) { $Class -join ',' } else { $null })
        $levels = $(if ($PSBoundParameters.ContainsKey('Depth')) { [System.Nullable[int]]$Depth } else { $null })
        $size = $(if ($PSBoundParameters.ContainsKey('PageSize')) { [System.Nullable[int]]$PageSize } else { $null })
        $sortField = $(if ($Sort) { [System.Nullable[ExponentialCMS.Client.SortField]][ExponentialCMS.Client.SortField]$Sort } else { $null })
        $sortOrder = $null
        if ($Order -eq 'Ascending') { $sortOrder = [System.Nullable[ExponentialCMS.Client.SortOrder]][ExponentialCMS.Client.SortOrder]::Asc }
        if ($Order -eq 'Descending') { $sortOrder = [System.Nullable[ExponentialCMS.Client.SortOrder]][ExponentialCMS.Client.SortOrder]::Desc }
        $none = [System.Threading.CancellationToken]::None
    }

    process {
        foreach ($id in $LocationId) {
            $request = {
                param($limit, $offset, $cursor)
                $client.ListChildrenAsync($id, $lang, $aliases, $limit, $offset, $cursor, $sortField, $sortOrder, $classes, $levels, $none)
            }.GetNewClosure()
            try {
                Invoke-ExpPagedList -Cmdlet $PSCmdlet -Request $request -PageSize $size
            }
            catch {
                Write-ExpError -Cmdlet $PSCmdlet -ErrorRecord $_ -Target $id
            }
        }
    }
}
