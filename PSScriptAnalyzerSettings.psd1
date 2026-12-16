# PSScriptAnalyzer settings of the module (CI: Invoke-ScriptAnalyzer -Path out/ExponentialCMS -Recurse -Settings ...).
@{
    Severity = @('Error', 'Warning', 'Information')
    Rules    = @{
        PSUseCompatibleSyntax = @{
            Enable         = $true
            TargetVersions = @('5.1', '7.0')
        }
    }
}
