param(
  [ValidateSet("MemberServer", "WorkgroupMember", "DomainController")]
  [string]$ServerRole = "WorkgroupMember"
)

$ErrorActionPreference = 'Stop'
Write-Host "[*] Installing OSConfig module..."
Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Confirm:$false
Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
Install-Module -Name Microsoft.OSConfig -Scope AllUsers -Repository PSGallery -Force -Confirm:$false

Write-Host "[*] Verifying OSConfig installation..."
if (-not (Get-Module -ListAvailable -Name Microsoft.OSConfig)) {
  Write-Error "OSConfig module failed to install"
  exit 1
}

Write-Host "[*] Applying security baseline for role: $ServerRole"
$baseline = "SecurityBaseline/WindowsServer/2025/$ServerRole"
Set-OSConfigDesiredConfiguration -Scenario $baseline -Default
Set-OSConfigDesiredConfiguration -Scenario $baseline -Setting WinRMAllowBasicAuthService -Value 1

Write-Host "[*] Applying Defender Antivirus baseline..."
Set-OSConfigDesiredConfiguration -Scenario Defender/Antivirus/WindowsServer/2025 -Default

$basicAuth = (Get-Item WSMan:\localhost\Service\Auth\Basic).Value
$allowUnencrypted = (Get-Item WSMan:\localhost\Service\AllowUnencrypted).Value
if ("$basicAuth" -ne 'True' -or "$allowUnencrypted" -ne 'False') {
  throw 'Ludus bootstrap requires WinRM Basic with unencrypted traffic disabled.'
}

Write-Host "[*] Verifying baseline compliance..."
Get-OSConfigDesiredConfiguration -Scenario $baseline | ft Name, @{
  Name       = "Status"
  Expression = { $_.Compliance.Status }
}, @{
  Name       = "Reason"
  Expression = { $_.Compliance.Reason }
} -AutoSize -Wrap

Write-Host "[*] Baseline applied. A reboot is required for all changes to take effect."
