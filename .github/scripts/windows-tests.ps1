# Hosted Windows runs elevated and defaults new-object ownership to Administrators.
# Exercise normal app ownership without changing ACL checks, privileges or machine policy.
# https://learn.microsoft.com/en-us/windows/win32/secauthz/owner-of-a-new-object
param([switch]$ProbeOnly)
$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;

public sealed class PdfcraftTestOwner : IDisposable {
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool CloseHandle(IntPtr h);
    [DllImport("advapi32.dll", SetLastError=true)] static extern bool OpenProcessToken(IntPtr p, uint access, out IntPtr token);
    [DllImport("advapi32.dll", SetLastError=true)] static extern bool GetTokenInformation(IntPtr token, int kind, IntPtr data, int size, out int needed);
    [DllImport("advapi32.dll", SetLastError=true)] static extern bool SetTokenInformation(IntPtr token, int kind, IntPtr data, int size);
    IntPtr token, originalOwner, user, nextOwner;

    public PdfcraftTestOwner() {
        try {
            // TOKEN_QUERY | TOKEN_ADJUST_DEFAULT; only this process token is adjusted.
            if (!OpenProcessToken(GetCurrentProcess(), 0x88, out token)) Fail();
            originalOwner = Read(4); // TOKEN_OWNER
            user = Read(1);          // TOKEN_USER begins with the user's SID pointer.
            nextOwner = Marshal.AllocHGlobal(IntPtr.Size);
            Marshal.WriteIntPtr(nextOwner, Marshal.ReadIntPtr(user));
            if (!SetTokenInformation(token, 4, nextOwner, IntPtr.Size)) Fail();
        } catch { Dispose(); throw; }
    }
    IntPtr Read(int kind) {
        int needed;
        GetTokenInformation(token, kind, IntPtr.Zero, 0, out needed);
        if (needed <= 0) { Fail(); }
        IntPtr data = Marshal.AllocHGlobal(needed);
        if (!GetTokenInformation(token, kind, data, needed, out needed)) {
            int error = Marshal.GetLastWin32Error();
            Marshal.FreeHGlobal(data);
            throw new Win32Exception(error);
        }
        return data;
    }
    static void Fail() { throw new Win32Exception(Marshal.GetLastWin32Error()); }
    public void Dispose() {
        int error = 0;
        if (token != IntPtr.Zero && originalOwner != IntPtr.Zero &&
            !SetTokenInformation(token, 4, originalOwner, IntPtr.Size)) error = Marshal.GetLastWin32Error();
        foreach (IntPtr p in new[] { nextOwner, user, originalOwner })
            if (p != IntPtr.Zero) Marshal.FreeHGlobal(p);
        nextOwner = user = originalOwner = IntPtr.Zero;
        if (token != IntPtr.Zero) { CloseHandle(token); token = IntPtr.Zero; }
        if (error != 0) throw new Win32Exception(error);
    }
}
'@

$scope = $null
$probe = Join-Path $env:RUNNER_TEMP ('pdfcraft-owner-probe-' + [Guid]::NewGuid().ToString('N'))
$result = 0
try {
    $scope = [PdfcraftTestOwner]::new()
    $expected = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    # Prove child processes inherit the adjusted default owner, as cargo/rustc/tests must.
    $env:PDFCRAFT_OWNER_PROBE = $probe
    $code = '$f = [IO.File]::Open($env:PDFCRAFT_OWNER_PROBE, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write); $f.Dispose()'
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($code))
    & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -EncodedCommand $encoded
    if ($LASTEXITCODE -ne 0) { throw 'Child ownership probe failed' }
    $owner = (Get-Acl -LiteralPath $probe).GetOwner([Security.Principal.SecurityIdentifier]).Value
    if ($owner -ne $expected) { throw "Child file owner $owner does not match user $expected" }
    Write-Host "Verified child file owner equals current user: $owner"
    if (-not $ProbeOnly) {
        & cargo test --workspace --locked --profile low-disk --no-fail-fast
        $result = $LASTEXITCODE
    }
} finally {
    if (Test-Path -LiteralPath $probe) { Remove-Item -LiteralPath $probe -Force }
    Remove-Item Env:PDFCRAFT_OWNER_PROBE -ErrorAction SilentlyContinue
    if ($null -ne $scope) { $scope.Dispose() }
}
exit $result
