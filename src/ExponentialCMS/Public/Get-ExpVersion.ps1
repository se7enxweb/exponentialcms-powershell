# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later

function Get-ExpVersion {
    <#
    .SYNOPSIS
    Gets the contract version of an Exponential site: API version, schema hashes, kernel, siteaccess.

    .DESCRIPTION
    Reads GET /api/content/v1/version. SchemaHash is the hash of the site's OpenAPI document; when it differs from
    ClientSchemaHash (the contract the module's client was generated from), the site's contract has changed since.

    .PARAMETER Connection
    The connection to read from (from Connect-ExpSite -PassThru); default: the default connection.

    .EXAMPLE
    Get-ExpVersion

    Api Kernel       Siteaccess SchemaHash   ClientSchemaHash
    --- ------       ---------- ----------   ----------------
      1 6.0.15stable site       da5fb4df49c5 da5fb4df49c5

    .OUTPUTS
    ExponentialCMS.Client.ContractVersion, with the added property ClientSchemaHash.

    .LINK
    Connect-ExpSite
    #>
    [CmdletBinding()]
    [OutputType('ExponentialCMS.Client.ContractVersion')]
    param(
        [psobject] $Connection
    )

    $active = Get-ExpActiveConnection -Cmdlet $PSCmdlet -Connection $Connection
    try {
        $version = Wait-ExpTask -Task $active.Client.GetVersionAsync([System.Threading.CancellationToken]::None)
        Add-Member -InputObject $version -MemberType NoteProperty -Name ClientSchemaHash `
            -Value ([ExponentialCMS.Client.ExponentialClient]::ContractSchemaHash) -PassThru
    }
    catch {
        Write-ExpError -Cmdlet $PSCmdlet -ErrorRecord $_ -Target $active.ApiUrl
    }
}
