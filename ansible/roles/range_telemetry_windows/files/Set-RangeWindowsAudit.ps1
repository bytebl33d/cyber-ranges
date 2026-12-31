[CmdletBinding(SupportsShouldProcess)]
param()

$Ansible.Changed = $false
Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;

public static class RangeAuditPolicy {
    [StructLayout(LayoutKind.Sequential)]
    private struct Policy {
        public Guid Subcategory;
        public uint Flags;
        public Guid Category;
    }

    [DllImport("advapi32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.U1)]
    private static extern bool AuditQuerySystemPolicy(ref Guid subcategory, uint count, out IntPtr policy);

    [DllImport("advapi32.dll")]
    private static extern void AuditFree(IntPtr buffer);

    public static uint Read(Guid subcategory) {
        IntPtr buffer;
        if (!AuditQuerySystemPolicy(ref subcategory, 1, out buffer))
            throw new Win32Exception(Marshal.GetLastWin32Error());
        try {
            return ((Policy)Marshal.PtrToStructure(buffer, typeof(Policy))).Flags;
        } finally {
            AuditFree(buffer);
        }
    }
}
'@

# GUIDs are independent of OS display language. Add missing bits only.
$baseline = [ordered]@{
    '0cce9215' = 3 # Logon
    '0cce9217' = 2 # Account Lockout
    '0cce921b' = 1 # Special Logon
    '0cce922b' = 1 # Process Creation (no command-line policy)
    '0cce922f' = 3 # Audit Policy Change
    '0cce9235' = 3 # User Account Management
    '0cce9237' = 1 # Security Group Management
    '0cce923f' = 3 # Credential Validation
}
foreach ($entry in $baseline.GetEnumerator()) {
    $guid = [guid]"$($entry.Key)-69ae-11d9-bed3-505054503030"
    $missing = $entry.Value -band (-bnot [RangeAuditPolicy]::Read($guid))
    if (-not $missing) { continue }
    $Ansible.Changed = $true
    if ($Ansible.CheckMode) { continue }
    $arguments = @('/set', "/subcategory:$($guid.ToString('B'))")
    if ($missing -band 1) { $arguments += '/success:enable' }
    if ($missing -band 2) { $arguments += '/failure:enable' }
    $output = & "$env:SystemRoot\System32\auditpol.exe" @arguments
    if ($LASTEXITCODE -ne 0) { throw "auditpol failed for ${guid}: $output" }
}

$log = [System.Diagnostics.Eventing.Reader.EventLogConfiguration]::new('Microsoft-Windows-PowerShell/Operational')
try {
    if (-not $log.IsEnabled) {
        $Ansible.Changed = $true
        if (-not $Ansible.CheckMode) {
            $log.IsEnabled = $true
            $log.SaveChanges()
        }
    }
} finally {
    $log.Dispose()
}
