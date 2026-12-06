# 8b. Password Writeback Permissions.ps1
# IAMLab - Phase 7, Step 5b: let Entra Connect write cloud password resets back to AD
# Grants the Entra Connect AD connector account (MSOL_*) reset/change password and
# unlock rights on Corp\Users ONLY - the same least-privilege scoping used for helpdesk
# delegation. Admin accounts are out of scope. Run on SYNC01 as a Domain Admin.
# Prerequisite: password writeback enabled in Entra Connect (Optional features) and in
# Entra admin center > Password reset > On-premises integration.

# AD tools needed by the AdSyncConfig module (RSAT-ADDS-Tools provides dsacls.exe)
Install-WindowsFeature RSAT-AD-PowerShell, RSAT-ADDS-Tools

# Find the Entra Connect AD connector (service) account
$msol = (Get-ADUser -Filter "Name -like 'MSOL_*'" | Select-Object -First 1).Name
Write-Host "Connector account: $msol"

# Grant writeback permissions scoped to Corp\Users
Import-Module "C:\Program Files\Microsoft Azure Active Directory Connect\AdSyncConfig\AdSyncConfig.psm1"
Set-ADSyncPasswordWritebackPermissions -ADConnectorAccountName $msol `
  -ADConnectorAccountDomain "iamlab.internal" `
  -ADobjectDN "OU=Users,OU=Corp,DC=iamlab,DC=internal"

# Verify writeback is enabled on the cloud connector
$aad = (Get-ADSyncConnector | Where-Object Name -like "*- AAD").Name
Get-ADSyncAADPasswordResetConfiguration -Connector $aad

# Note: writeback enforces on-prem password policy, including minimum password age.
