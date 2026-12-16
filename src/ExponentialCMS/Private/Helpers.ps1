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


function Receive-ExpTask {
    <#
    .SYNOPSIS
    Waits for a task of the client and writes its result. A failed request becomes a non-terminating error of the
    calling function (nothing is thrown, so no other error record appears); the result is then nothing.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCmdlet] $Cmdlet,

        [Parameter(Mandatory = $true)]
        [System.Threading.Tasks.Task] $Task,

        [object] $Target
    )

    # WaitAny waits without throwing; the outcome is read from the task.
    $null = [System.Threading.Tasks.Task]::WaitAny([System.Threading.Tasks.Task[]]@($Task))
    if ($Task.IsFaulted) {
        $exception = $Task.Exception.InnerException
        if ($null -eq $exception) {
            $exception = $Task.Exception
        }
        Write-ExpError -Cmdlet $Cmdlet -Exception $exception -Target $Target
        return
    }
    if ($Task.IsCanceled) {
        Write-ExpError -Cmdlet $Cmdlet -Exception (New-Object -TypeName System.Threading.Tasks.TaskCanceledException -ArgumentList 'The request timed out.') -Target $Target
        return
    }
    $Task.Result
}

function Write-ExpError {
    <#
    .SYNOPSIS
    Writes a failed request as a non-terminating error of the calling function, with a category that says what went
    wrong; any other exception stops the function.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCmdlet] $Cmdlet,

        [Parameter(Mandatory = $true)]
        [System.Exception] $Exception,

        [object] $Target
    )

    $category = [System.Management.Automation.ErrorCategory]::NotSpecified
    $id = 'ExpRequestFailed'
    $terminating = $false
    if ($Exception -is [ExponentialCMS.Client.ExponentialApiException]) {
        $id = 'ExpApi' + $Exception.StatusCode
        if ($Exception -is [ExponentialCMS.Client.ExponentialNotFoundException]) { $category = 'ObjectNotFound' }
        elseif ($Exception -is [ExponentialCMS.Client.ExponentialUnauthorizedException]) { $category = 'AuthenticationError' }
        elseif ($Exception -is [ExponentialCMS.Client.ExponentialForbiddenException]) { $category = 'PermissionDenied' }
        elseif ($Exception -is [ExponentialCMS.Client.ExponentialBadRequestException]) { $category = 'InvalidArgument' }
        elseif ($Exception -is [ExponentialCMS.Client.ExponentialRateLimitedException]) { $category = 'LimitsExceeded' }
        else { $category = 'ResourceUnavailable' }
    }
    elseif ($Exception -is [System.Net.Http.HttpRequestException]) {
        $id = 'ExpConnectionFailed'
        $category = 'ConnectionError'
    }
    elseif ($Exception -is [System.OperationCanceledException]) {
        $id = 'ExpTimeout'
        $category = 'OperationTimeout'
    }
    else {
        $terminating = $true
    }

    $record = New-Object -TypeName System.Management.Automation.ErrorRecord -ArgumentList @(
        $Exception, $id, [System.Management.Automation.ErrorCategory]$category, $Target
    )
    if ($terminating) {
        $Cmdlet.ThrowTerminatingError($record)
    }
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
    Writes the items of the paged list operation Children or Search, following nextCursor, honoring -First, -Skip and
    -IncludeTotalCount of the calling function. Arguments holds the other arguments of the operation.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCmdlet] $Cmdlet,

        [Parameter(Mandatory = $true)]
        [psobject] $Client,

        [Parameter(Mandatory = $true)]
        [ValidateSet('Children', 'Search')]
        [string] $Operation,

        [Parameter(Mandatory = $true)]
        [hashtable] $Arguments,

        [object] $Target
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
    $limit = $Arguments.PageSize
    if ($null -eq $limit -and $first -lt 100) {
        $limit = [int][Math]::Max([uint64]1, $first)
    }
    $none = [System.Threading.CancellationToken]::None

    $emitted = [uint64]0
    $cursor = $null
    $firstPage = $true
    while ($firstPage -or $emitted -lt $first) {
        if ($Operation -eq 'Children') {
            $task = $Client.ListChildrenAsync($Arguments.LocationId, $Arguments.Language, $Arguments.ImageAliases, $limit, $offset,
                $cursor, $Arguments.Sort, $Arguments.Order, $Arguments.Classes, $Arguments.Depth, $none)
        }
        else {
            $task = $Client.SearchAsync($Arguments.Query, $Arguments.Classes, $Arguments.ParentLocationId, $Arguments.Language,
                $Arguments.ImageAliases, $limit, $offset, $cursor, $none)
        }
        $page = Receive-ExpTask -Cmdlet $Cmdlet -Task $task -Target $Target
        if ($null -eq $page) {
            return
        }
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
