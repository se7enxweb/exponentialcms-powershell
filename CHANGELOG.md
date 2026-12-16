# Changelog

## 0.0.1

- Added: The PowerShell module ExponentialCMS on the .NET client ExponentialCMS.Client 0.0.1: `Connect-ExpSite`
  (anonymous, API key or access token as secure strings; checks the site's contract version), `Disconnect-ExpSite`,
  `Get-ExpVersion`, `Get-ExpContent` (`-Id`, `-RemoteId`, `-Path`), `Get-ExpLocation`, `Get-ExpChildren` and
  `Search-ExpContent` (cursor paging with `-First`, `-Skip`, `-IncludeTotalCount`), and `Resolve-ExpUrl` (URL aliases
  and full addresses).
- Added: Pipeline input by value and by property name (content into `Get-ExpLocation` and `Get-ExpChildren`), failed
  requests as non-terminating errors with categories (ObjectNotFound, AuthenticationError ...), a table view of
  content and the property `FieldValues` (the fields as PowerShell objects).
- Added: Comment-based help for every function, Pester 5 tests against a mock server on Windows PowerShell 5.1 and
  PowerShell 7 (Windows, Linux, macOS), PSScriptAnalyzer in CI, and the Publish workflow (GitHub release with the module
  as a zip, PowerShell Gallery).
