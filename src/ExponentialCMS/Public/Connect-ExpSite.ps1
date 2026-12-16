# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later

function Connect-ExpSite {
    <#
    .SYNOPSIS
    Connects to an Exponential site: the other ExponentialCMS functions read from it.

    .DESCRIPTION
    Creates a client of the site's content REST API (/api/content/v1) and checks it by reading the contract version
    (GET /version), unless -SkipCheck is given. The connection becomes the default of the session: every other function
    uses it unless it is given -Connection. Without -ApiKey or -AccessToken the requests run as the anonymous user of
    the site.

    .PARAMETER Url
    The address of the site (https://www.example.com), of a siteaccess (https://www.example.com/eng) or directly of its
    API (https://www.example.com/api/content/v1).

    .PARAMETER ApiKey
    A personal API key of the site (expk_..., scope read), as a secure string. Sent as Authorization: Bearer.

    .PARAMETER AccessToken
    An OAuth2 access token, as a secure string. Sent as Authorization: Bearer.

    .PARAMETER Language
    The translation to read (eng-GB) when a function is not given one; default: the languages of the siteaccess.

    .PARAMETER TimeoutSec
    How long a request may take, in seconds (default 100).

    .PARAMETER SkipCheck
    Does not read the version: connects without a request.

    .PARAMETER PassThru
    Returns the connection, to pass to other functions with -Connection (to work with several sites at once).

    .EXAMPLE
    Connect-ExpSite https://demo.exponential.earth

    Connects anonymously to the demo site.

    .EXAMPLE
    $key = Read-Host -AsSecureString -Prompt 'API key'
    Connect-ExpSite -Url https://www.example.com -ApiKey $key -Language eng-GB

    Connects with a personal API key and reads British English.

    .EXAMPLE
    $demo = Connect-ExpSite https://demo.exponential.earth -PassThru
    Get-ExpChildren -LocationId 2 -Connection $demo

    Keeps the connection in a variable and passes it on.

    .OUTPUTS
    ExponentialCMS.Connection, with -PassThru: Url, ApiUrl, Kernel, SchemaHash, Authenticated and Client (the
    ExponentialCMS.Client.ExponentialClient).

    .LINK
    https://github.com/se7enxweb/exponentialcms-powershell
    #>
    [CmdletBinding(DefaultParameterSetName = 'Anonymous')]
    [OutputType('ExponentialCMS.Connection')]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [Uri] $Url,

        [Parameter(Mandatory = $true, ParameterSetName = 'ApiKey')]
        [System.Security.SecureString] $ApiKey,

        [Parameter(Mandatory = $true, ParameterSetName = 'AccessToken')]
        [System.Security.SecureString] $AccessToken,

        [string] $Language,

        [ValidateRange(1, 3600)]
        [int] $TimeoutSec = 100,

        [switch] $SkipCheck,

        [switch] $PassThru
    )

    if (-not $Url.IsAbsoluteUri -or ($Url.Scheme -ne 'https' -and $Url.Scheme -ne 'http')) {
        $record = New-Object -TypeName System.Management.Automation.ErrorRecord -ArgumentList @(
            (New-Object -TypeName System.ArgumentException -ArgumentList "The address '$Url' is not an http or https address."),
            'ExpInvalidUrl', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Url
        )
        $PSCmdlet.ThrowTerminatingError($record)
    }

    $options = New-Object -TypeName ExponentialCMS.Client.ExponentialClientOptions
    $options.BaseUrl = $Url
    $options.Timeout = [TimeSpan]::FromSeconds($TimeoutSec)
    $options.UserAgent = 'ExponentialCMS-PowerShell/' + $MyInvocation.MyCommand.Module.Version + ' (' + $PSVersionTable.PSEdition + ' ' + $PSVersionTable.PSVersion + ')'
    if ($Language) {
        $options.Language = $Language
    }
    if ($PSCmdlet.ParameterSetName -eq 'ApiKey') {
        $options.ApiKey = ConvertFrom-ExpSecureString -SecureString $ApiKey
    }
    elseif ($PSCmdlet.ParameterSetName -eq 'AccessToken') {
        $options.AccessToken = ConvertFrom-ExpSecureString -SecureString $AccessToken
    }

    $client = New-Object -TypeName ExponentialCMS.Client.ExponentialClient -ArgumentList @(, $options)
    $version = $null
    if (-not $SkipCheck) {
        try {
            $version = Wait-ExpTask -Task $client.GetVersionAsync([System.Threading.CancellationToken]::None)
        }
        catch {
            $client.Dispose()
            Write-ExpError -Cmdlet $PSCmdlet -ErrorRecord $_ -Target $Url
            return
        }
    }

    $connection = [pscustomobject]@{
        PSTypeName    = 'ExponentialCMS.Connection'
        Url           = $Url
        ApiUrl        = $client.ApiBaseUrl
        Kernel        = $(if ($null -ne $version) { $version.Kernel } else { $null })
        SchemaHash    = $(if ($null -ne $version) { $version.SchemaHash } else { $null })
        Authenticated = ($PSCmdlet.ParameterSetName -ne 'Anonymous')
        Client        = $client
    }

    # The previous default connection is not disposed: it may still be in use through -Connection.
    $script:ExpConnection = $connection
    Write-Verbose -Message ("Connected to {0} (kernel {1}, schema {2})." -f $connection.ApiUrl, $connection.Kernel, $connection.SchemaHash)

    if ($PassThru) {
        $connection
    }
}
