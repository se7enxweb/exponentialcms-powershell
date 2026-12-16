# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later

function Get-ExpLocation {
    <#
    .SYNOPSIS
    Gets the content at locations (nodes) of the content tree of an Exponential site.

    .DESCRIPTION
    Reads GET /locations/{locationId}: the content at a location, with that location in its Location property (Id,
    ParentId, Depth, PathString, Hidden, UrlAlias ...). Location 2 is the top of the content tree. Location ids can come
    from the pipeline, also as the MainLocationId of content.

    .PARAMETER LocationId
    The location (node) ids.

    .PARAMETER Language
    The translation to read (eng-GB); default: the connection's, else the languages of the siteaccess.

    .PARAMETER ImageAlias
    The image aliases image fields list (default: the site's rest.ini ImageAliases[]).

    .PARAMETER Connection
    The connection to read from (from Connect-ExpSite -PassThru); default: the default connection.

    .EXAMPLE
    Get-ExpLocation 2

    The top of the content tree.

    .EXAMPLE
    (Get-ExpLocation 60).Location | Format-List

    .EXAMPLE
    Get-ExpContent -Id 57 | Get-ExpLocation

    The content at the main location of content 57.

    .OUTPUTS
    ExponentialCMS.Client.Content

    .LINK
    Get-ExpChildren
    #>
    [CmdletBinding()]
    [OutputType('ExponentialCMS.Client.Content')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('MainLocationId', 'NodeId')]
        [long[]] $LocationId,

        [string] $Language,

        [string[]] $ImageAlias,

        [psobject] $Connection
    )

    begin {
        $active = Get-ExpActiveConnection -Cmdlet $PSCmdlet -Connection $Connection
        $lang = $(if ($Language) { $Language } else { $null })
        $aliases = $(if ($ImageAlias) { $ImageAlias -join ',' } else { $null })
    }

    process {
        foreach ($id in $LocationId) {
            try {
                Wait-ExpTask -Task $active.Client.GetLocationAsync($id, $lang, $aliases, [System.Threading.CancellationToken]::None)
            }
            catch {
                Write-ExpError -Cmdlet $PSCmdlet -ErrorRecord $_ -Target $id
            }
        }
    }
}
