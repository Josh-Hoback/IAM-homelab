# 06a-New-Joiner.ps1
# IAMLab - Phase 5, Step 6: JOINER
# Onboards a new hire: creates the account in their department OU, sets manager,
# and grants role-based access through the department role group (birthright access).

param(
  [Parameter(Mandatory)][string]$FirstName,
  [Parameter(Mandatory)][string]$LastName,
  [Parameter(Mandatory)][ValidateSet("HR","Finance","IT","Sales")][string]$Department,
  [Parameter(Mandatory)][string]$Title,
  [Parameter(Mandatory)][string]$Manager
)
$ErrorActionPreference = "Stop"
$usersOU = "OU=Users,OU=Corp,DC=iamlab,DC=internal"
$sam = ($FirstName.Substring(0,1) + $LastName).ToLower()

# Safety checks: no duplicate usernames, manager must exist
if (Get-ADUser -Filter "SamAccountName -eq '$sam'") { throw "Account '$sam' already exists." }
$null = Get-ADUser $Manager

$pw = Read-Host "Initial password for $sam" -AsSecureString
New-ADUser -Name "$FirstName $LastName" -GivenName $FirstName -Surname $LastName -DisplayName "$FirstName $LastName" `
  -SamAccountName $sam -UserPrincipalName "$sam@IAMLabCorp.onmicrosoft.com" `
  -Department $Department -Title $Title -Company "IAMLab Corp" -Manager $Manager `
  -Path "OU=$Department,$usersOU" -AccountPassword $pw -ChangePasswordAtLogon $true -Enabled $true

# Birthright access: department role group (+ managers group if applicable)
Add-ADGroupMember "GG-$Department-Staff" -Members $sam
if ($Title -like "*Manager*") { Add-ADGroupMember GG-Managers -Members $sam }

Write-Host "JOINER: created $sam in $Department, reporting to $Manager" -ForegroundColor Green
Get-ADPrincipalGroupMembership $sam | Select-Object Name