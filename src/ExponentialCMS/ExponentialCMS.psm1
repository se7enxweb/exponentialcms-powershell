# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
# The module ExponentialCMS: loads the .NET client (lib/) and the functions (Public/, Private/).

$script:LibPath = Join-Path -Path $PSScriptRoot -ChildPath 'lib'
$script:ExpConnection = $null

# The client is a netstandard2.0 library. Windows PowerShell 5.1 (.NET Framework) has no binding redirects for its
# dependencies (System.Text.Json, System.Memory ...), so a resolver hands out the copies in lib/ whatever version is
# asked for. It is C#, not a script block: the runtime may ask from a thread without a runspace.
if (-not ('ExponentialCMS.PowerShell.AssemblyResolver' -as [type])) {
    Add-Type -Language CSharp -TypeDefinition @'
using System;
using System.IO;
using System.Reflection;

namespace ExponentialCMS.PowerShell
{
    public static class AssemblyResolver
    {
        private static string _path;

        public static void Register(string path)
        {
            if (_path != null)
            {
                return;
            }

            _path = path;
            AppDomain.CurrentDomain.AssemblyResolve += Resolve;
        }

        private static Assembly Resolve(object sender, ResolveEventArgs args)
        {
            string file = Path.Combine(_path, new AssemblyName(args.Name).Name + ".dll");
            return File.Exists(file) ? Assembly.LoadFrom(file) : null;
        }
    }
}
'@
}
[ExponentialCMS.PowerShell.AssemblyResolver]::Register($script:LibPath)

if (-not ('ExponentialCMS.Client.ExponentialClient' -as [type])) {
    Add-Type -Path (Join-Path -Path $script:LibPath -ChildPath 'ExponentialCMS.Client.dll')
}

# Windows PowerShell 5.1 offers only TLS 1.0 by default; sites need TLS 1.2 (and 1.3 where the system has it).
if ($PSVersionTable.PSEdition -ne 'Core') {
    $protocols = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    if ([enum]::GetNames([Net.SecurityProtocolType]) -contains 'Tls13') {
        $protocols = $protocols -bor [Net.SecurityProtocolType]::Tls13
    }
    [Net.ServicePointManager]::SecurityProtocol = $protocols
}

foreach ($folder in @('Private', 'Public')) {
    foreach ($file in Get-ChildItem -Path (Join-Path -Path $PSScriptRoot -ChildPath $folder) -Filter '*.ps1') {
        . $file.FullName
    }
}

$ExecutionContext.SessionState.Module.OnRemove = {
    if ($null -ne $script:ExpConnection) {
        $script:ExpConnection.Client.Dispose()
        $script:ExpConnection = $null
    }
}
