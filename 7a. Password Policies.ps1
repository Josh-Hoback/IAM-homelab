# 7a. Password Policies.ps1
# IAMLab - Phase 6, Steps 1-2: domain password/lockout policy + fine-grained policy for admins
# Follows current NIST SP 800-63B / Microsoft baseline guidance:
# long passwords, no forced expiry, lockout after repeated failures.

# ---------------------------------------------------------------
# STEP 1: Domain-wide default policy (applies to all users)
# ---------------------------------------------------------------
Set-ADDefaultDomainPasswordPolicy -Identity iamlab.internal `
  -MinPasswordLength 12 `
  -ComplexityEnabled $true `
  -PasswordHistoryCount 24 `
  -MinPasswordAge 1.00:00:00 `
  -MaxPasswordAge 0 `
  -LockoutThreshold 5 `
  -LockoutDuration 00:15:00 `
  -LockoutObservationWindow 00:15:00
# 12+ chars, complexity on, last 24 passwords blocked, 1-day minimum age (stops history cycling),
# no expiry, 5 bad attempts in 15 min = 15-minute lockout

# ---------------------------------------------------------------
# STEP 2: Fine-grained password policy (PSO) for privileged accounts
# ---------------------------------------------------------------
New-ADFineGrainedPasswordPolicy -Name "PSO-Admins" -Precedence 10 `
  -MinPasswordLength 16 `
  -ComplexityEnabled $true `
  -PasswordHistoryCount 24 `
  -MinPasswordAge 1.00:00:00 `
  -MaxPasswordAge 0 `
  -ReversibleEncryptionEnabled $false `
  -LockoutThreshold 3 `
  -LockoutDuration 00:30:00 `
  -LockoutObservationWindow 00:30:00
# Admins: 16+ chars, 3 bad attempts in 30 min = 30-minute lockout

# PSOs apply to users or GLOBAL groups (not OUs); lower precedence number wins on overlap
Add-ADFineGrainedPasswordPolicySubject PSO-Admins -Subjects "Domain Admins","GG-Helpdesk"

# ---------------------------------------------------------------
# VERIFY
# ---------------------------------------------------------------
Get-ADDefaultDomainPasswordPolicy
Get-ADUserResultantPasswordPolicy adm-mreed   # should return PSO-Admins
Get-ADUserResultantPasswordPolicy dkim        # should return nothing (falls back to domain default)