# 06c-Remove-Leaver.ps1
# IAMLab - Phase 5, Step 6: LEAVER
# Offboards an employee: disables first (immediate cutoff), scrambles the password,
# strips all group access, stamps who/when/why, moves to Disabled OU, and writes an audit record.
# The account is kept (not deleted) for audit trail, file ownership, and possible rehire.

param(
  [Parameter(Mandatory)][string]$Identity,
  [string]$Reason = "Employee departure"
)
$ErrorActionPreference = "Stop"
$user = Get-ADUser $Identity -Properties MemberOf, Department, Title
$groupNames = $user.MemberOf | ForEach-Object { (Get-ADGroup $_).Name }
$by = "$env:USERDOMAIN\$env:USERNAME"

# 1. Cut off access immediately
Disable-ADAccount $user

# 2. Scramble the password so the account can't simply be re-enabled and used
$random = -join ((33..126) | Get-Random -Count 24 | ForEach-Object { [char]$_ })
Set-ADAccountPassword $user -Reset -NewPassword (ConvertTo-SecureString $random -AsPlainText -Force)

# 3. Remove every group membership (Domain Users is the primary group and stays)
foreach ($g in $user.MemberOf) { Remove-ADGroupMember $g -Members $user -Confirm:$false }

# 4. Stamp the account and clear the manager link
Set-ADUser $user -Description "Disabled $(Get-Date -Format yyyy-MM-dd) by $by - $Reason" -Clear manager

# 5. Park it in the Disabled OU
Move-ADObject $user -TargetPath "OU=Disabled,OU=Corp,DC=iamlab,DC=internal"

# 6. Audit record
[pscustomobject]@{
  Date = Get-Date -Format s; User = $user.SamAccountName; Name = $user.Name
  Department = $user.Department; Title = $user.Title
  GroupsRemoved = ($groupNames -join ";"); Reason = $Reason; By = $by
} | Export-Csv C:\LabLogs\leavers.csv -Append -NoTypeInformation

Write-Host "LEAVER: $Identity disabled, $($groupNames.Count) group(s) removed, moved to Disabled" -ForegroundColor Red