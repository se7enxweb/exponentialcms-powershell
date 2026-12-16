# Owner checklist: publishing ExponentialCMS to the PowerShell Gallery

What only the owner can do; the repository and its workflows are ready. Done items are marked.

## PowerShell Gallery (API key; the Gallery has no trusted publishing)

1. [x] PowerShell Gallery account, package owner `Exponential` (https://www.powershellgallery.com/profiles/Exponential).
2. [x] API key with the scope "push new packages and package versions", glob `*`, created 2026-12-16,
   **expires one year later, about 2027-12-16**. Kept root-only on the cluster node at
   `/root/.config/psgallery/exponential-publish.apikey` (0600).
3. [x] Repository secret `PSGALLERY_API_KEY` of se7enxweb/exponentialcms-powershell, set from that file
   (`gh secret set PSGALLERY_API_KEY -R se7enxweb/exponentialcms-powershell < /root/.config/psgallery/exponential-publish.apikey`).
   Only `.github/workflows/publish.yml` reads it, only on a pushed tag `v<version>`, with `Publish-Module -NuGetApiKey`.
4. [ ] Before about 2027-12-16: create a new key (same scope; narrow the glob to `ExponentialCMS` if no other module
   is published from this account), replace the file and set the secret again with the command above, then delete the
   old key in the Gallery. An expired key makes the publish step fail; the tag and GitHub release are then already
   out, so re-run only the failed job after renewing (the step skips a version that is already on the Gallery).
5. [ ] Optional: add a second owner to the module after the first publish; turn on two-factor authentication.

## Release

1. Choose the version from what is published, never from memory:
   `git fetch --tags && git tag -l 'v*' --sort=version:refname | tail -5`, `gh release list`, and
   `Find-Module ExponentialCMS -AllVersions`. The last position counts on (0.0.9, 0.0.10).
2. Set `VERSION` and `ModuleVersion` in `src/ExponentialCMS/ExponentialCMS.psd1` to it (the build refuses a mismatch),
   raise `CLIENT_VERSION` when a newer ExponentialCMS.Client is wanted, add the `## <version>` section to
   `CHANGELOG.md`, commit to `main`, wait for green CI.
3. Push the tag `v<version>`. The Publish workflow checks that the tag is on `main` and equals `VERSION`, builds,
   tests, creates the GitHub release with the module zip and publishes to the Gallery.
4. A published version is permanent: never delete or move a tag, never replace a release asset, never unlist to "fix"
   one. A mistake is fixed by the next version.

## nuget.org

The module ships the .NET client ExponentialCMS.Client from nuget.org; its account, trusted publishing policy and
checklist are in https://github.com/se7enxweb/exponentialcms-client-dotnet (OWNER-CHECKLIST.md).
