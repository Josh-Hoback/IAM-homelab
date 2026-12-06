# Set-HelpdeskDelegation.ps1
# IAMLab - Phase 5, Step 5: least-privilege helpdesk delegation
# Creates a separate admin account for the helpdesk tech, adds it to GG-Helpdesk,
# and delegates password reset / force change / unlock on Corp\Users only.

# 1. Separate admin account for Marcus Reed (password prompted, not stored)
$pw = Read-Host "Password for adm-mreed" -AsSecureString
New-ADUser -Name "Marcus Reed (Admin)" -SamAccountName adm-mreed -UserPrincipalName "adm-mreed@iamlab.internal" `
  -Path "OU=Admins,OU=Corp,DC=iamlab,DC=internal" -AccountPassword $pw -Enabled $true `
  -Description "Helpdesk admin account for mreed"

# 2. Admin account goes in the Helpdesk role group; everyday account comes out
Add-ADGroupMember GG-Helpdesk -Members adm-mreed
Remove-ADGroupMember GG-Helpdesk -Members mreed -Confirm:$false

# 3. Delegate three rights on user objects in Corp\Users (not Admins, not built-in accounts)
$ou = "OU=Users,OU=Corp,DC=iamlab,DC=internal"
dsacls $ou /I:S /G "IAMLAB\GG-Helpdesk:CA;Reset Password;user"   # reset password
dsacls $ou /I:S /G "IAMLAB\GG-Helpdesk:RPWP;pwdLastSet;user"     # force change at next logon
dsacls $ou /I:S /G "IAMLAB\GG-Helpdesk:RPWP;lockoutTime;user"    # unlock account