# Contributing

Pull requests are welcome at https://github.com/se7enxweb/exponentialcms-powershell.

- **The module stays a thin layer over the .NET client** (ExponentialCMS.Client, version in `CLIENT_VERSION`): what
  the API can do belongs in the client, what makes it pleasant in a shell (pipeline input, paging, errors, formats)
  belongs here.
- **Windows PowerShell 5.1 stays supported**: no `??`, `?:`, `::new()` on generic types, `ForEach-Object -Parallel`
  or other syntax and cmdlets newer than 5.1. CI runs the tests on 5.1 and on PowerShell 7 (Windows, Linux, macOS).
- **Every exported function has comment-based help** with a synopsis, a description, every parameter and at least one
  example; the tests check it.
- **PSScriptAnalyzer stays clean** with `PSScriptAnalyzerSettings.psd1`.
- **Tests are part of the change** (`tests/ExponentialCMS.Tests.ps1`, Pester 5, against `tests/mock_server.py`).
- **CHANGELOG.md:** add a line under `## Unreleased`, starting with `Added:`, `Updated:`, `Removed:` or `Renamed:`.
- **Commit messages** start with the same prefixes and say what changed and why.
- **Style:** American English, and the product name Exponential.

## License of contributions

Contributions are accepted under the same three licenses as the project: MIT OR LGPL-2.1-or-later OR
GPL-2.0-or-later (see [LICENSING.md](LICENSING.md)).
