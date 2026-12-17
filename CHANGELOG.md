# Changelog

## 0.0.3

- Updated: `Get-ExpContent -Path` and `Resolve-ExpUrl` send the address as both `urlAlias` and `path`. 0.0.2 sent only
  `urlAlias`, which installations on a kernel before the 6.0.15 contract do not know (they answer "path is required");
  the kernel takes `urlAlias` when both are sent. Still on ExponentialCMS.Client 0.0.2.

## 0.0.2

- Updated: The module runs on the .NET client ExponentialCMS.Client 0.0.2 (`CLIENT_VERSION`), generated from the
  kernel's extended contract (schema `50720e4973cc`) with every kernel feature set.
- Updated: `Get-ExpContent -Path` and `Resolve-ExpUrl` send the address as `urlAlias`, which `GET /resolve` takes now;
  `path` is deprecated.
- Updated: The stand-in installation of the tests serves the extended contract and resolves `urlAlias`.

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
