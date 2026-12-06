# 06b-Move-Employee.ps1
# IAMLab - Phase 5, Step 6: MOVER
# Handles a role change: REMOVES old department access before granting the new one
# (prevents access creep), then updates attributes and moves the account to the new OU.

param(
  [Parameter(Mandatory)][string]$Identity,
  [Parameter(Mandatory)][ValidateSet("HR","Finance","IT","Sales")][string]$NewDepartment,
  [Parameter(Mandatory)][string]$NewTitle,
  [Parameter(Mandatory)][string]$NewManager
)
$ErrorActionPreference = "Stop"
$usersOU = "OU=Users,OU=Corp,DC=iamlab,DC=internal"
$user = Get-ADUser $Identity -Properties Department, Title
$oldDept  = $user.Department
$oldTitle = $user.Title
$null = Get-ADUser $NewManager

# 1. Take away old role access
Remove-ADGroupMember "GG-$oldDept-Staff" -Members $user -Confirm:$false
if ($oldTitle -like "*Manager*" -and $NewTitle -notlike "*Manager*") {
  Remove-ADGroupMember GG-Managers -Members $user -Confirm:$false
}

# 2. Grant new role access
Add-ADGroupMember "GG-$NewDepartment-Staff" -Members $user
if ($NewTitle -like "*Manager*") { Add-ADGroupMember GG-Managers -Members $user }

# 3. Update identity attributes and location
Set-ADUser $user -Department $NewDepartment -Title $NewTitle -Manager $NewManager
Move-ADObject $user -TargetPath "OU=$NewDepartment,$usersOU"

Write-Host "MOVER: $Identity moved $oldDept -> $NewDepartment ($oldTitle -> $NewTitle)" -ForegroundColor Yellow
Get-ADPrincipalGroupMembership $Identity | Select-Object Name