# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
# Pester 5 tests of the built module (out/ExponentialCMS) against tests/mock_server.py at $env:EXP_MOCK_URL
# (default http://127.0.0.1:8765). Windows PowerShell 5.1 and PowerShell 7.

BeforeAll {
    $script:ModulePath = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'out/ExponentialCMS/ExponentialCMS.psd1'
    Import-Module -Name $script:ModulePath -Force
    $script:Url = if ($env:EXP_MOCK_URL) { $env:EXP_MOCK_URL } else { 'http://127.0.0.1:8765' }
}

AfterAll {
    Remove-Module -Name ExponentialCMS -Force -ErrorAction SilentlyContinue
}

Describe 'The module' {
    It 'has a valid manifest' {
        $manifest = Test-ModuleManifest -Path $script:ModulePath
        $manifest.Version | Should -Be ([version](Get-Content -Path (Join-Path -Path $PSScriptRoot -ChildPath '../VERSION') -Raw).Trim())
    }

    It 'exports the functions' {
        $names = (Get-Command -Module ExponentialCMS).Name | Sort-Object
        $names | Should -Be @('Connect-ExpSite', 'Disconnect-ExpSite', 'Get-ExpChildren', 'Get-ExpContent', 'Get-ExpLocation',
            'Get-ExpVersion', 'Resolve-ExpUrl', 'Search-ExpContent')
    }

    It 'documents <_>' -ForEach @('Connect-ExpSite', 'Disconnect-ExpSite', 'Get-ExpChildren', 'Get-ExpContent', 'Get-ExpLocation',
        'Get-ExpVersion', 'Resolve-ExpUrl', 'Search-ExpContent') {
        $help = Get-Help -Name $_ -Full
        $help.Synopsis | Should -Not -BeNullOrEmpty
        $help.description | Should -Not -BeNullOrEmpty
        @($help.examples.example).Count | Should -BeGreaterThan 0
        $common = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters + @('First', 'Skip', 'IncludeTotalCount')
        foreach ($parameter in (Get-Command -Name $_).Parameters.Keys | Where-Object { $common -notcontains $_ }) {
            $text = ($help.parameters.parameter | Where-Object { $_.name -eq $parameter }).description.Text
            $text | Should -Not -BeNullOrEmpty -Because "-$parameter of $_ needs help"
        }
    }

    It 'needs a connection' {
        { Get-ExpVersion -ErrorAction Stop } | Should -Throw -ExpectedMessage '*Connect-ExpSite*'
    }
}

Describe 'Against the mock server' {
    BeforeAll {
        Connect-ExpSite -Url $script:Url
    }

    It 'reads the version' {
        $version = Get-ExpVersion
        $version.Kernel | Should -Be '6.0.15stable'
        $version.Api | Should -Be 1
        $version.ClientSchemaHash | Should -Match '^[0-9a-f]{12}$'
    }

    It 'reads content by id, remote id and path' {
        (Get-ExpContent -Id 101).Name | Should -Be 'Fitness basics'
        (Get-ExpContent -RemoteId 'remote-103').Id | Should -Be 103
        (Get-ExpContent -Path '/healthy-breakfast').Id | Should -Be 102
        (101, 102 | Get-ExpContent).Name | Should -Be @('Fitness basics', 'Healthy breakfast')
    }

    It 'reads fields' {
        $content = Get-ExpContent -Id 101
        $content.GetText('body') | Should -Be 'How to start with fitness.'
        $content.FieldValues.body.text | Should -Be 'How to start with fitness.'
        $content.FieldValues.image.width | Should -Be 1200
        $content.FieldValues.tags | Should -Be @('fitness', 'start')
        (Get-ExpContent -Id 102).FieldValues.image | Should -BeNullOrEmpty
    }

    It 'reads a location' {
        $top = Get-ExpLocation -LocationId 2
        $top.Name | Should -Be 'Home'
        $top.Location.Id | Should -Be 2
        (Get-ExpContent -Id 101 | Get-ExpLocation).Location.Id | Should -Be 201
    }

    It 'lists children page by page' {
        (Get-ExpChildren -LocationId 2 -PageSize 2).Name | Should -Be @('Fitness basics', 'Healthy breakfast', 'Running in winter')
        (Get-ExpChildren 2 -First 2).Name | Should -Be @('Fitness basics', 'Healthy breakfast')
        (Get-ExpChildren 2 -Skip 1 -PageSize 1).Name | Should -Be @('Healthy breakfast', 'Running in winter')
        (Get-ExpChildren 2 -Class folder).Name | Should -Be 'Running in winter'
        (Get-ExpChildren 2 -Sort Published -Order Descending -Depth 1).Count | Should -Be 3
    }

    It 'takes content from the pipeline' {
        @(Get-ExpLocation 2 | Get-ExpChildren).Count | Should -Be 3
        @(Get-ExpChildren 2 | Get-ExpChildren).Count | Should -Be 0
    }

    It 'searches' {
        (Search-ExpContent -Query fitness).Id | Should -Be @(101, 102)
        (Search-ExpContent fitness -First 1 -PageSize 1).Id | Should -Be 101
        $total = Search-ExpContent fitness -IncludeTotalCount -First 0
        [uint64]$total.psobject.BaseObject | Should -Be 2
    }

    It 'resolves addresses' {
        (Resolve-ExpUrl -Url "$($script:Url)/fitness-basics?ref=1").Id | Should -Be 101
        (Resolve-ExpUrl 'healthy-breakfast').Id | Should -Be 102
        (Resolve-ExpUrl '/').Id | Should -Be 1
        ('/running-in-winter' | Resolve-ExpUrl).Id | Should -Be 103
    }

    It 'writes a non-terminating error for what is not there' {
        $found = Get-ExpContent -Id 101, 9999, 102 -ErrorAction SilentlyContinue -ErrorVariable failures
        $found.Id | Should -Be @(101, 102)
        $failures.Count | Should -Be 1
        $failures[0].CategoryInfo.Category | Should -Be 'ObjectNotFound'
        $failures[0].TargetObject | Should -Be 9999
        $failures[0].Exception.GetType().FullName | Should -Be 'ExponentialCMS.Client.ExponentialNotFoundException'
        $failures[0].Exception.RequestId | Should -Be 'mock-1'
        { Get-ExpLocation 999 -ErrorAction Stop } | Should -Throw
    }

    It 'sends the API key and reports a bad one' {
        $bad = ConvertTo-SecureString -String 'expk_wrong' -AsPlainText -Force
        $null = Connect-ExpSite -Url $script:Url -ApiKey $bad -ErrorAction SilentlyContinue -ErrorVariable failures
        $failures[0].CategoryInfo.Category | Should -Be 'AuthenticationError'

        $good = ConvertTo-SecureString -String 'expk_test' -AsPlainText -Force
        $connection = Connect-ExpSite -Url $script:Url -ApiKey $good -PassThru
        $connection.Authenticated | Should -BeTrue
        $connection.Kernel | Should -Be '6.0.15stable'
        (Get-ExpVersion -Connection $connection).Api | Should -Be 1
    }

    It 'works with several connections' {
        $other = Connect-ExpSite -Url "$($script:Url)/api/content/v1" -SkipCheck -PassThru
        (Get-ExpChildren 2 -Connection $other -First 1).Name | Should -Be 'Fitness basics'
        Disconnect-ExpSite -Connection $other
    }

    It 'disconnects' {
        Disconnect-ExpSite
        { Get-ExpVersion -ErrorAction Stop } | Should -Throw -ExpectedMessage '*Connect-ExpSite*'
    }
}
