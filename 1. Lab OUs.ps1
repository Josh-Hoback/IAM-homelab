# 01-New-LabOUs.ps1
# IAMLab - Phase 5, Step 1: OU structure
# Builds the Corp OU tree, moves CLIENT01 into Workstations,
# and redirects newly joined computers to that OU by default.

$base = "DC=iamlab,DC=internal"
$corp = "OU=Corp,$base"

# Top-level company OU
New-ADOrganizationalUnit -Name "Corp" -Path $base

# Second level
"Users","Groups","Computers","Admins","Service Accounts","Disabled" | ForEach-Object {
  New-ADOrganizationalUnit -Name $_ -Path $corp
}

# Department OUs for users
"HR","Finance","IT","Sales" | ForEach-Object {
  New-ADOrganizationalUnit -Name $_ -Path "OU=Users,$corp"
}

# Group OUs (AGDLP: role groups vs resource groups)
"Role Groups","Resource Groups" | ForEach-Object {
  New-ADOrganizationalUnit -Name $_ -Path "OU=Groups,$corp"
}

# Workstations OU
New-ADOrganizationalUnit -Name "Workstations" -Path "OU=Computers,$corp"

# Move the existing client into a GPO-manageable OU
Get-ADComputer CLIENT01 | Move-ADObject -TargetPath "OU=Workstations,OU=Computers,$corp"

# New domain-joined computers land in Workstations instead of the default Computers container
redircmp "OU=Workstations,OU=Computers,$corp"