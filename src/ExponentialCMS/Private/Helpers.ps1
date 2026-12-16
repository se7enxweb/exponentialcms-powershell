# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
# Helpers of the public functions; not exported.

function Get-ExpActiveConnection {
    <#
    .SYNOPSIS
    The connection a function works with: the one given, else the one of the last Connect-ExpSite.
    #>
    [CmdletBinding()]
    [OutputType([psobject])]
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCmdlet] $Cmdlet,

        [psobject] $Connection
    )

    if ($null -ne $Connection) {
        return $Connection
    }
    if ($null -ne $script:ExpConnection) {
        return $script:ExpConnection
    }
    $record = New-Object -TypeName System.Management.Automation.ErrorRecord -ArgumentList @(
        (New-Object -TypeName System.InvalidOperationException -ArgumentList 'No Exponential site is connected: run Connect-ExpSite first, or pass -Connection.'),
        'ExpNotConnected',
        [System.Management.Automation.ErrorCategory]::ConnectionError,
        $null
    )
    $Cmdlet.ThrowTerminatingError($record)
}

function Wait-ExpTask {
    <#
    .SYNOPSIS
    Waits for a task of the client and returns its result; throws the client's own exception, not the wrapper PowerShell puts around exceptions of .NET methods.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.Threading.Tasks.Task] $Task
    )

    try {
        $Task.GetAwaiter().GetResult()
    }
    catch {
        $exception = $_.Exception
        while ($exception -is [System.Management.Automation.MethodInvocationException] -and $null -ne $exception.InnerException) {
            $exception = $exception.InnerException
        }
        throw $exception
    }
}

function Write-ExpError {
    <#
    .SYNOPSIS
    Writes a failed request as a non-terminating error of the calling function, with a category that says what went wrong; anything else is thrown on.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCmdlet] $Cmdlet,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ErrorRecord] $ErrorRecord,

        [object] $Target
    )

    $exception = $ErrorRecord.Exception
    while ($exception -is [System.Management.Automation.MethodInvocationException] -and $null -ne $exception.InnerException) {
        $exception = $exception.InnerException
    }

    $category = $null
    $id = 'ExpRequestFailed'
    if ($exception -is [ExponentialCMS.Client.ExponentialApiException]) {
        $id = 'ExpApi' + $exception.StatusCode
        if ($exception -is [ExponentialCMS.Client.ExponentialNotFoundException]) { $category = 'ObjectNotFound' }
        elseif ($exception -is [ExponentialCMS.Client.ExponentialUnauthorizedException]) { $category = 'AuthenticationError' }
        elseif ($exception -is [ExponentialCMS.Client.ExponentialForbiddenException]) { $category = 'PermissionDenied' }
        elseif ($exception -is [ExponentialCMS.Client.ExponentialBadRequestException]) { $category = 'InvalidArgument' }
        elseif ($exception -is [ExponentialCMS.Client.ExponentialRateLimitedException]) { $category = 'LimitsExceeded' }
        else { $category = 'ResourceUnavailable' }
    }
    elseif ($exception -is [System.Net.Http.HttpRequestException]) {
        $id = 'ExpConnectionFailed'
        $category = 'ConnectionError'
    }
    elseif ($exception -is [System.Threading.Tasks.TaskCanceledException]) {
        $id = 'ExpTimeout'
        $category = 'OperationTimeout'
    }

    if ($null -eq $category) {
        $Cmdlet.ThrowTerminatingError($ErrorRecord)
    }
    $record = New-Object -TypeName System.Management.Automation.ErrorRecord -ArgumentList @(
        $exception, $id, [System.Management.Automation.ErrorCategory]$category, $Target
    )
    $Cmdlet.WriteError($record)
}

function ConvertFrom-ExpSecureString {
    <#
    .SYNOPSIS
    The text of a secure string (an API key or token), to hand it to the client.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [System.Security.SecureString] $SecureString
    )

    (New-Object -TypeName System.Net.NetworkCredential -ArgumentList @('', $SecureString)).Password
}

function Invoke-ExpPagedList {
    <#
    .SYNOPSIS
    Writes the items of a paged list operation, following nextCursor, honoring -First, -Skip and -IncludeTotalCount. Request is a script block that takes (limit, offset, cursor) and returns the task of one page.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCmdlet] $Cmdlet,

        [Parameter(Mandatory = $true)]
        [scriptblock] $Request,

        [System.Nullable[int]] $PageSize
    )

    $paging = $Cmdlet.PagingParameters
    $first = [uint64]::MaxValue
    $offset = $null
    $wantTotal = $false
    if ($null -ne $paging) {
        $first = $paging.First
        if ($paging.Skip -gt 0) {
            $offset = [int]$paging.Skip
        }
        $wantTotal = [bool]$paging.IncludeTotalCount
    }
    $limit = $PageSize
    if ($null -eq $limit -and $first -lt 100) {
        $limit = [int][Math]::Max([uint64]1, $first)
    }

    $emitted = [uint64]0
    $cursor = $null
    $firstPage = $true
    while ($firstPage -or $emitted -lt $first) {
        $page = Wait-ExpTask -Task (& $Request $limit $offset $cursor)
        if ($firstPage -and $wantTotal) {
            $paging.NewTotalCount([uint64]$page.Total, 1.0)
        }
        $firstPage = $false
        foreach ($item in $page.Items) {
            if ($emitted -ge $first) {
                break
            }
            $item
            $emitted++
        }
        if ($null -eq $page.NextCursor -or $page.Items.Count -eq 0) {
            break
        }
        $cursor = $page.NextCursor
        $offset = $null
    }
}
