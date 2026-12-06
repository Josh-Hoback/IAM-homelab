# 7c. Audit Report.ps1
# IAMLab - Phase 6, Step 4: identity audit / investigation report
# Pulls key identity events from the DC Security log and shows who was affected and who acted.
# Requires the "DC - Audit Policy" GPO (Advanced Audit Policy, Success + Failure on:
# Credential Validation, Kerberos Authentication Service, User Account Management,
# Security Group Management, Logon). Run on DC01 as an administrator.

param(
  [int]$Hours = 3    # how far back to look; e.g. .\7c.ps1 -Hours 24
)

$names = @{
  4720 = 'User created'
  4722 = 'User enabled'
  4725 = 'User disabled'
  4724 = 'Password reset'
  4728 = 'Added to global group'
  4729 = 'Removed from global group'
  4732 = 'Added to domain local group'
  4733 = 'Removed from domain local group'
  4740 = 'Account locked out'
  4767 = 'Account unlocked'
  4771 = 'Kerberos pre-auth failed (bad password)'
}

Get-WinEvent -FilterHashtable @{
    LogName   = 'Security'
    Id        = [int[]]$names.Keys
    StartTime = (Get-Date).AddHours(-$Hours)
  } -ErrorAction SilentlyContinue |
  ForEach-Object {
    # Pull named fields out of the event XML
    $d = @{}
    ([xml]$_.ToXml()).Event.EventData.Data | ForEach-Object { $d[$_.Name] = $_.'#text' }
    [pscustomobject]@{
      Time   = $_.TimeCreated
      ID     = $_.Id
      Event  = $names[$_.Id]
      Target = $d['TargetUserName']    # user affected, or the GROUP for group events
      Member = $d['MemberName']        # person added/removed (group events only)
      By     = $d['SubjectUserName']   # admin who made the change (blank for sign-in failures)
    }
  } | Sort-Object Time | Format-Table -AutoSize -Wrap

# Event IDs worth memorizing:
#   4740 lockout (DC) | 4771 bad password, Kerberos (DC) | 4625 failed logon (on the client)
#   4728/4729 global group add/remove | 4720 user created | 4725 user disabled