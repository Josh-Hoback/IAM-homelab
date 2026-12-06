# 00a-Install-ADForest.ps1
# IAMLab - Phase 3: create the iamlab.internal forest on DC01
# Prerequisites (done in Phase 2): static IP 10.10.10.10, computer renamed to DC01.
# The DSRM (Directory Services Restore Mode) password is prompted for, not stored.

# 1. Install the AD DS role and management tools
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools

# 2. Promote to the first domain controller in a new forest (reboots automatically)
Import-Module ADDSDeployment
Install-ADDSForest `
  -DomainName "iamlab.internal" `
  -DomainNetbiosName "IAMLAB" `
  -ForestMode "Win2025" `
  -DomainMode "Win2025" `
  -InstallDns:$true `
  -CreateDnsDelegation:$false `
  -DatabasePath "C:\Windows\NTDS" `
  -LogPath "C:\Windows\NTDS" `
  -SysvolPath "C:\Windows\SYSVOL" `
  -NoRebootOnCompletion:$false `
  -Force:$true

# ---- Run the section below AFTER the reboot, signed in as IAMLAB\Administrator ----

# 3. DC uses itself for DNS; internet lookups forwarded to Cloudflare
# Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 127.0.0.1
# Add-DnsServerForwarder -IPAddress 1.1.1.1

# 4. Reverse lookup zone for the lab subnet
# Add-DnsServerPrimaryZone -NetworkId "10.10.10.0/24" -ReplicationScope Forest