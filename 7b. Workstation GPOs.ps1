# 7b. Workstation GPOs.ps1
# IAMLab - Phase 6, Step 3: Group Policy for workstations and users
# Computer GPO linked to the Workstations OU; user GPO linked to Corp\Users (not Admins),
# so admin accounts in the Admins OU are not restricted.

$wks = "OU=Workstations,OU=Computers,OU=Corp,DC=iamlab,DC=internal"
$usr = "OU=Users,OU=Corp,DC=iamlab,DC=internal"

# ---------------------------------------------------------------
# Computer policy: workstation security baseline
# ---------------------------------------------------------------
New-GPO -Name "WKS - Security Baseline" -Comment "Idle lock, logon banner, hide last user" | New-GPLink -Target $wks
$sys = "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System"
Set-GPRegistryValue -Name "WKS - Security Baseline" -Key $sys -ValueName InactivityTimeoutSecs   -Type DWord  -Value 900   # lock after 15 min idle
Set-GPRegistryValue -Name "WKS - Security Baseline" -Key $sys -ValueName DontDisplayLastUserName -Type DWord  -Value 1     # hide last signed-in user
Set-GPRegistryValue -Name "WKS - Security Baseline" -Key $sys -ValueName legalnoticecaption      -Type String -Value "Authorized Use Only"
Set-GPRegistryValue -Name "WKS - Security Baseline" -Key $sys -ValueName legalnoticetext         -Type String -Value "This system is the property of IAMLab Corp. Activity is monitored. Unauthorized use is prohibited."

# ---------------------------------------------------------------
# User policy: standard employees can't change system settings
# ---------------------------------------------------------------
New-GPO -Name "USR - Restrict Control Panel" -Comment "Blocks Control Panel and Settings for standard users" | New-GPLink -Target $usr
Set-GPRegistryValue -Name "USR - Restrict Control Panel" `
  -Key "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" `
  -ValueName NoControlPanel -Type DWord -Value 1

# ---------------------------------------------------------------
# Verify links
# ---------------------------------------------------------------
Get-GPInheritance -Target $wks | Select-Object -ExpandProperty GpoLinks | Select-Object DisplayName, Enabled
Get-GPInheritance -Target $usr | Select-Object -ExpandProperty GpoLinks | Select-Object DisplayName, Enabled

# Test on CLIENT01: gpupdate /force, restart, then
#   gpresult /r /scope computer  (as admin)  -> WKS - Security Baseline
#   gpresult /r                  (as dkim)   -> USR - Restrict Control Panel