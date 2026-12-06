# 04-New-LabShares.ps1
# IAMLab - Phase 5, Step 4: role-based file shares
# Creates department folders, applies NTFS permissions to the DL resource groups,
# and publishes SMB shares with Access-Based Enumeration.
# Design: share permissions broad (Authenticated Users: Change), real control in NTFS.
# Note: in production these would live on a member file server, not a domain controller.

# 1. Folders and sample files
"HR","Finance","Sales","Public" | ForEach-Object {
  New-Item -ItemType Directory -Path "C:\Shares\$_" -Force
}
Set-Content "C:\Shares\HR\Employee-Reviews.txt"     "Confidential HR data"
Set-Content "C:\Shares\Finance\Budget-2027.txt"     "Confidential budget"
Set-Content "C:\Shares\Sales\Pipeline.txt"          "Sales pipeline"
Set-Content "C:\Shares\Public\Company-Handbook.txt" "Welcome to IAMLab Corp"

# 2. NTFS permissions
#    /inheritance:r removes inherited defaults; F = Full, M = Modify, RX = Read & execute
#    (OI)(CI) = applies to files and subfolders
icacls "C:\Shares\HR"      /inheritance:r /grant:r "Administrators:(OI)(CI)F" "SYSTEM:(OI)(CI)F" "IAMLAB\DL-Share-HR-Modify:(OI)(CI)M"
icacls "C:\Shares\Finance" /inheritance:r /grant:r "Administrators:(OI)(CI)F" "SYSTEM:(OI)(CI)F" "IAMLAB\DL-Share-Finance-Modify:(OI)(CI)M" "IAMLAB\DL-Share-Finance-Read:(OI)(CI)RX"
icacls "C:\Shares\Sales"   /inheritance:r /grant:r "Administrators:(OI)(CI)F" "SYSTEM:(OI)(CI)F" "IAMLAB\DL-Share-Sales-Modify:(OI)(CI)M"
icacls "C:\Shares\Public"  /inheritance:r /grant:r "Administrators:(OI)(CI)F" "SYSTEM:(OI)(CI)F" "IAMLAB\DL-Share-Public-Read:(OI)(CI)RX"

# 3. SMB shares with Access-Based Enumeration (users only see folders they can open)
"HR","Finance","Sales","Public" | ForEach-Object {
  New-SmbShare -Name $_ -Path "C:\Shares\$_" `
    -ChangeAccess "Authenticated Users" -FullAccess "Administrators" `
    -FolderEnumerationMode AccessBased
}