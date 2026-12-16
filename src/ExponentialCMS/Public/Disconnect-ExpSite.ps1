# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later

function Disconnect-ExpSite {
    <#
    .SYNOPSIS
    Closes a connection to an Exponential site.

    .DESCRIPTION
    Disposes the client of the connection. Without -Connection it closes the default connection of the session (the one
    of the last Connect-ExpSite); the other functions then need a new Connect-ExpSite.

    .PARAMETER Connection
    The connection to close (from Connect-ExpSite -PassThru); default: the default connection.

    .EXAMPLE
    Disconnect-ExpSite

    Closes the default connection.

    .OUTPUTS
    None.

    .LINK
    Connect-ExpSite
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(ValueFromPipeline = $true)]
        [psobject] $Connection
    )

    process {
        $target = $Connection
        if ($null -eq $target) {
            $target = $script:ExpConnection
        }
        if ($null -eq $target) {
            Write-Verbose -Message 'No Exponential site is connected.'
            return
        }
        $target.Client.Dispose()
        if ([object]::ReferenceEquals($target, $script:ExpConnection)) {
            $script:ExpConnection = $null
        }
    }
}
