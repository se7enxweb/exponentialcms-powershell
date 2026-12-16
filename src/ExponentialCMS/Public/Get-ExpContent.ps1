# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later

function Get-ExpContent {
    <#
    .SYNOPSIS
    Gets content of an Exponential site by its id, its remote id or its path (URL alias).

    .DESCRIPTION
    Reads GET /content/{id}, /content/remote/{remoteId} or /resolve?path=... of the content REST API. Each item is an
    ExponentialCMS.Client.Content: Id, Name, ClassIdentifier, Location, Url, Published, Modified and Fields (the values
    of its fields, which depend on its class; read one with $content.GetText('body') or
    $content.GetField[ExponentialCMS.Client.RichText]('body')). Ids, remote ids and paths can come from the pipeline;
    one that is not there, or not readable, is a non-terminating error and the others are still read.

    .PARAMETER Id
    The content object ids.

    .PARAMETER RemoteId
    The remote ids of the content objects.

    .PARAMETER Path
    URL aliases of the site (/about/company); / is the root of the siteaccess.

    .PARAMETER Language
    The translation to read (eng-GB); default: the connection's, else the languages of the siteaccess.

    .PARAMETER ImageAlias
    The image aliases image fields list (default: the site's rest.ini ImageAliases[]).

    .PARAMETER Connection
    The connection to read from (from Connect-ExpSite -PassThru); default: the default connection.

    .EXAMPLE
    Get-ExpContent -Id 57

    .EXAMPLE
    Get-ExpContent -RemoteId f3e90596361e31d496d4026eb624c983 -Language ger-DE

    .EXAMPLE
    '/about', '/contact' | Get-ExpContent -Path { $_ }

    .EXAMPLE
    (Get-ExpContent -Id 57).GetText('body')

    The plain text of the field body.

    .OUTPUTS
    ExponentialCMS.Client.Content

    .LINK
    Get-ExpLocation

    .LINK
    Resolve-ExpUrl
    #>
    [CmdletBinding(DefaultParameterSetName = 'Id')]
    [OutputType('ExponentialCMS.Client.Content')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'Id', ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('ContentId')]
        [long[]] $Id,

        [Parameter(Mandatory = $true, ParameterSetName = 'RemoteId', ValueFromPipelineByPropertyName = $true)]
        [string[]] $RemoteId,

        [Parameter(Mandatory = $true, ParameterSetName = 'Path', ValueFromPipelineByPropertyName = $true)]
        [Alias('UrlAlias')]
        [string[]] $Path,

        [string] $Language,

        [string[]] $ImageAlias,

        [psobject] $Connection
    )

    begin {
        $active = Get-ExpActiveConnection -Cmdlet $PSCmdlet -Connection $Connection
        $lang = $(if ($Language) { $Language } else { $null })
        $aliases = $(if ($ImageAlias) { $ImageAlias -join ',' } else { $null })
        $none = [System.Threading.CancellationToken]::None
    }

    process {
        $keys = $(switch ($PSCmdlet.ParameterSetName) { 'Id' { $Id } 'RemoteId' { $RemoteId } 'Path' { $Path } })
        foreach ($key in $keys) {
            try {
                switch ($PSCmdlet.ParameterSetName) {
                    'Id' { $task = $active.Client.GetContentAsync([long]$key, $lang, $aliases, $none) }
                    'RemoteId' { $task = $active.Client.GetContentByRemoteIdAsync([string]$key, $lang, $aliases, $none) }
                    'Path' { $task = $active.Client.ResolvePathAsync([string]$key, $lang, $aliases, $none) }
                }
                Wait-ExpTask -Task $task
            }
            catch {
                Write-ExpError -Cmdlet $PSCmdlet -ErrorRecord $_ -Target $key
            }
        }
    }
}
