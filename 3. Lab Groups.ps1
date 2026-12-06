$grp = "OU=Groups,OU=Corp,DC=iamlab,DC=internal"

# Role groups (Global)
"GG-HR-Staff","GG-Finance-Staff","GG-IT-Staff","GG-Sales-Staff","GG-Managers","GG-Helpdesk" | ForEach-Object {
  New-ADGroup -Name $_ -GroupScope Global -GroupCategory Security -Path "OU=Role Groups,$grp" -Description "Role group"
}

# Resource groups (Domain Local)
"DL-Share-HR-Modify","DL-Share-Finance-Modify","DL-Share-Finance-Read","DL-Share-Sales-Modify","DL-Share-Public-Read" | ForEach-Object {
  New-ADGroup -Name $_ -GroupScope DomainLocal -GroupCategory Security -Path "OU=Resource Groups,$grp" -Description "Resource group"
}

# A -> G: put users in role groups based on their Department attribute
foreach ($d in "HR","Finance","IT","Sales") {
  Add-ADGroupMember -Identity "GG-$d-Staff" -Members (Get-ADUser -Filter "Department -eq '$d'")
}
Add-ADGroupMember GG-Managers -Members mlopez,rchen,epetrova,jwalker
Add-ADGroupMember GG-Helpdesk -Members mreed

# G -> DL: nest role groups into resource groups
Add-ADGroupMember DL-Share-HR-Modify      -Members GG-HR-Staff
Add-ADGroupMember DL-Share-Finance-Modify -Members GG-Finance-Staff
Add-ADGroupMember DL-Share-Finance-Read   -Members GG-Managers
Add-ADGroupMember DL-Share-Sales-Modify   -Members GG-Sales-Staff
Add-ADGroupMember DL-Share-Public-Read    -Members GG-HR-Staff,GG-Finance-Staff,GG-IT-Staff,GG-Sales-Staff