@{
    RootModule           = 'ExponentialCMS.psm1'
    ModuleVersion        = '0.0.3'
    CompatiblePSEditions = @('Desktop', 'Core')
    GUID                 = 'ea9a1ab2-e96d-4224-a9e4-0d5d89e16ac8'
    Author               = '7x (se7enx.com)'
    CompanyName          = '7x'
    Copyright            = '(c) 2026 7x (se7enx.com); Exponential Foundation and 7x. MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later.'
    Description          = 'Reads Exponential CMS sites through their content REST API (/api/content/v1): content by id, remote id or path, locations, children, search and URL aliases. Built on the .NET client ExponentialCMS.Client. Windows PowerShell 5.1 and PowerShell 7.4+ on Windows, Linux and macOS.'
    PowerShellVersion    = '5.1'
    DotNetFrameworkVersion = '4.6.2'
    FormatsToProcess     = @('ExponentialCMS.Format.ps1xml')
    TypesToProcess       = @('ExponentialCMS.Types.ps1xml')
    FunctionsToExport    = @(
        'Connect-ExpSite',
        'Disconnect-ExpSite',
        'Get-ExpVersion',
        'Get-ExpContent',
        'Get-ExpLocation',
        'Get-ExpChildren',
        'Search-ExpContent',
        'Resolve-ExpUrl'
    )
    CmdletsToExport      = @()
    VariablesToExport    = @()
    AliasesToExport      = @()
    PrivateData          = @{
        PSData = @{
            Tags         = @('Exponential', 'ExponentialCMS', 'CMS', 'Headless', 'REST', 'Content', 'PSEdition_Desktop', 'PSEdition_Core', 'Windows', 'Linux', 'MacOS')
            LicenseUri   = 'https://github.com/se7enxweb/exponentialcms-powershell/blob/main/LICENSING.md'
            ProjectUri   = 'https://github.com/se7enxweb/exponentialcms-powershell'
            ReleaseNotes = 'https://github.com/se7enxweb/exponentialcms-powershell/blob/main/CHANGELOG.md'
        }
    }
}
