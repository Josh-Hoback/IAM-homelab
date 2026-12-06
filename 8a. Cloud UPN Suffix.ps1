# 8a. Cloud UPN Suffix.ps1
# IAMLab - Phase 7, Step 2: make employee sign-in names cloud-ready
# .internal can't be verified in Microsoft Entra ID, so employees are moved to the
# tenant's verified onmicrosoft.com domain before syncing. In production this would be
# the company's email domain (e.g. dkim@company.com). Run on DC01 as a Domain Admin.
# Admin accounts (Corp\Admins) and the built-in Administrator are deliberately NOT changed:
# they are never synced to the cloud.

$suffix = "IAMLabCorp.onmicrosoft.com"   # tenant's verified domain

# 1. Register the suffix in the forest
Get-ADForest | Set-ADForest -UPNSuffixes @{Add = $suffix}

# 2. Move employee accounts (Corp\Users only) to the new suffix
Get-ADUser -Filter * -SearchBase "OU=Users,OU=Corp,DC=iamlab,DC=internal" | ForEach-Object {
  Set-ADUser $_ -UserPrincipalName "$($_.SamAccountName)@$suffix"
}

# 3. Verify
(Get-ADForest).UPNSuffixes
Get-ADUser -Filter * -SearchBase "OU=Users,OU=Corp,DC=iamlab,DC=internal" |
  Select-Object Name, UserPrincipalName | Sort-Object Name | Format-Table -AutoSize
