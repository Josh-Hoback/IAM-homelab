# 00b-Configure-DHCP.ps1
# IAMLab - Phase 4: DHCP on DC01
# Installs DHCP, authorizes it in AD, and creates the client scope.
# Clients get DC01 as their DNS server so they can locate the domain.

# 1. Install the role and create the DHCP security groups
Install-WindowsFeature DHCP -IncludeManagementTools
netsh dhcp add securitygroups

# 2. Authorize the DHCP server in Active Directory (blocks rogue DHCP servers)
Add-DhcpServerInDC -DnsName dc01.iamlab.internal -IPAddress 10.10.10.10

# 3. Client address pool: 10.10.10.100 - 10.10.10.200
Add-DhcpServerv4Scope -Name "IAMLab Clients" -StartRange 10.10.10.100 -EndRange 10.10.10.200 -SubnetMask 255.255.255.0

# 4. Scope options: gateway, DNS (must be the DC), domain suffix
Set-DhcpServerv4OptionValue -ScopeId 10.10.10.0 -Router 10.10.10.1 -DnsServer 10.10.10.10 -DnsDomain iamlab.internal

# 5. Mark post-install configuration complete (clears the Server Manager warning flag)
Set-ItemProperty -Path registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\ServerManager\Roles\12 -Name ConfigurationState -Value 2

Restart-Service DHCPServer