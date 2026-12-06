# IAM Home Lab: Hybrid Identity with Active Directory & Microsoft Entra ID

**Joshua Hoback** · U.S. Army veteran · Journeyman electrician · CompTIA Security+ · Google Cybersecurity Professional Certificate · [LinkedIn](https://www.linkedin.com/in/joshua-hoback/)

A hands-on identity and access management lab built from scratch in VirtualBox. It models a small company ("IAMLab Corp") on Windows Server 2025 Active Directory, synchronized to Microsoft Entra ID, and covers the core work of an IAM analyst: account lifecycle (joiner / mover / leaver), role-based access control, least-privilege delegation, password policy, Group Policy, security auditing, and hybrid identity. Nearly everything on-prem is automated in PowerShell.

**At a glance:** 3 VMs · 12-employee company · 11 security groups · 15 PowerShell scripts · 2 Conditional Access policies · 1 SAML application · 28 documented troubleshooting cases · built November–December 2026

## Highlights
- **Identity lifecycle automation.** PowerShell joiner, mover and leaver scripts. Movers lose old access before gaining new access; leavers are disabled, stripped of groups and logged to an audit file, and their cloud account is removed automatically at the next sync.
- **Role-based access, proven end to end.** AGDLP groups drive NTFS permissions; tests from a domain-joined client show each role sees and changes only what it should.
- **Least privilege.** Helpdesk can reset and unlock standard users only, using a separate admin account; admins get a stricter password policy.
- **Cloud identity security.** Microsoft Entra Connect sync, self-service password reset with writeback to AD, Conditional Access MFA with a break-glass account, and SAML single sign-on restricted by group.
- **Documented like production work.** Design decisions, a lab-vs-production comparison, and every problem hit along the way with its cause and fix.

| Joiner / mover / leaver automation | Conditional Access MFA | SAML single sign-on |
|:-:|:-:|:-:|
| <img src="Screenshots/05-6-dc01-jml-joiner-mover-leaver-runs.png" width="280" alt="JML scripts running"> | <img src="Screenshots/07-5-dkim-mfa-number-match-prompt.png" width="280" alt="MFA number-match prompt"> | <img src="Screenshots/07-6-iamshowcase-saml-claims-jwalker.png" width="280" alt="SAML claims received by the app"> |

---

## Contents
- [What this lab demonstrates](#what-this-lab-demonstrates)
- [Skills and evidence](#skills-and-evidence)
- [Environment](#environment)
- [Architecture](#architecture)
- [Build phases](#build-phases)
- [Access model (AGDLP)](#access-model-agdlp)
- [Cloud access model (Phase 7)](#cloud-access-model-phase-7)
- [Scripts](#scripts)
- [Key design decisions](#key-design-decisions)
- [Troubleshooting log](#troubleshooting-log)
- [Lab vs. production](#lab-vs-production)
- [Roadmap](#roadmap)
- [About me](#about-me)

---

## What this lab demonstrates

| Area | What was built |
|---|---|
| **Identity lifecycle** | Parameterized joiner, mover, and leaver scripts. Movers lose old access before gaining new access (prevents access creep). Leavers are disabled, stripped of groups, stamped, moved to a Disabled OU, and logged to an audit CSV. |
| **Role-based access control** | AGDLP model: users → role groups (Global) → resource groups (Domain Local) → NTFS permissions. Access is driven by the `Department` attribute. |
| **Least privilege** | Helpdesk can reset passwords, force password change, and unlock accounts for standard users only. Separate admin account (`adm-` prefix) for privileged work. |
| **Authentication policy** | NIST SP 800-63B aligned domain policy (12+ chars, no forced expiry, lockout after 5 failures) and a stricter fine-grained policy for admins (16+ chars, lockout after 3). |
| **Group Policy** | Computer baseline for workstations (idle lock, logon banner, hide last user) and a user restriction policy scoped to standard employees only. |
| **Auditing & investigation** | Advanced Audit Policy on the domain controller and a reusable report that shows who changed what (event IDs 4720, 4724, 4725, 4728/4729, 4740, 4767, 4771). |
| **Hybrid identity** | Microsoft Entra Connect Sync on a dedicated member server, OU-scoped to employees and groups only, with password hash sync. On-prem offboarding propagates to the cloud automatically. |
| **Self-service password reset** | SSPR piloted to one group, with password writeback: a user resets their password in the cloud with Authenticator and it is written back to on-prem AD within seconds, under on-prem password policy. |
| **Conditional Access & MFA** | Security defaults replaced with Conditional Access: MFA required for all users and legacy authentication blocked, rolled out via Report-only and What If, with a cloud-only break-glass account excluded. |
| **Application SSO (SAML)** | Non-gallery enterprise application federated with SAML 2.0, access restricted to a single synced role group; unassigned users are refused a token (AADSTS50105). |
| **Infrastructure** | AD DS forest, AD-integrated DNS with forwarder and reverse zone, authorized DHCP, domain-joined Windows 11 client, domain-joined member server. |

---

## Skills and evidence

| Skill | Evidence |
|---|---|
| AD forest and domain deployment | [Get-ADForest](Screenshots/03-dc01-get-adforest.png) · [Get-ADDomain](Screenshots/03-dc01-get-addomain.png) |
| DC networking and DNS | [Static IP](Screenshots/03-dc01-ipconfig-static-ip.png) · [DNS zones, forwarder, DHCP authorized](Screenshots/03-dc01-dns-zones-forwarder-dhcp-authorized.png) |
| DHCP and licensing | [Scope and license status](Screenshots/04-dc01-dhcp-scope-and-license-status.png) |
| Domain join | [Client network config](Screenshots/04-client01-ipconfig-whoami-domain.png) · [DC locator and ping](Screenshots/04-client01-nltest-and-ping-dc01.png) · [Settings › About](Screenshots/04-client01-settings-about-domain-joined.png) · [System properties](Screenshots/04-client01-system-properties-domain.png) · [Sign-in screen](Screenshots/04-client01-domain-sign-in-screen.png) |
| OU design | [OU list and redircmp](Screenshots/05-1-dc01-redircmp-and-ou-list.png) · [CLIENT01 in Workstations](Screenshots/05-1-dc01-aduc-client01-in-workstations-ou.png) |
| User provisioning | [Verification table](Screenshots/05-2-dc01-user-verification-table.png) · [HR users](Screenshots/05-2-dc01-aduc-hr-department-users.png) · [Organization tab](Screenshots/05-2-dc01-dkim-organization-tab.png) · [Direct reports](Screenshots/05-2-dc01-mlopez-direct-reports.png) · [Forced password change](Screenshots/05-2-client01-forced-password-change.png) |
| AGDLP / RBAC | [Nested membership check](Screenshots/05-3-dc01-agdlp-nested-membership-check.png) |
| File access control | [Finance NTFS permissions](Screenshots/05-4-dc01-finance-ntfs-permissions.png) · [Access denied for HR user](Screenshots/05-4-client01-dkim-denied-finance-share.png) |
| Least-privilege delegation | [Helpdesk ACL entries](Screenshots/05-5-dc01-helpdesk-delegation-acl.png) |
| Joiner / mover / leaver | [Script runs](Screenshots/05-6-dc01-jml-joiner-mover-leaver-runs.png) · [Leaver audit record](Screenshots/05-6-dc01-leaver-audit-csv-and-disabled-account.png) |
| Lockout policy | [Locked account and event 4740](Screenshots/06-1-dc01-lockout-search-and-event-4740.png) |
| Fine-grained password policy | [PSO-Admins and rejected short password](Screenshots/06-2-dc01-pso-admins-short-password-rejected.png) |
| Group Policy | [gpresult for a standard user](Screenshots/06-3-client01-gpresult-dkim-user-gpo.png) |
| Auditing and investigation | [Audit policy](Screenshots/06-4-dc01-auditpol-success-failure.png) · [Investigation report](Screenshots/06-4-dc01-audit-investigation-report.png) |
| Member server build | [SYNC01 static IP](Screenshots/07-1-sync01-ipconfig-static-ip.png) |
| Cloud-ready UPNs | [Daniel's UPN on the tenant suffix](Screenshots/07-2-dc01-dkim-cloud-upn-suffix.png) |
| Directory synchronization | [Synced users (on-prem sync: Yes)](Screenshots/07-3-entra-synced-users-on-prem-sync-yes.png) · [Tenant overview after first sync](Screenshots/07-3-entra-overview-13-users-14-groups.png) · [Entra Connect enabled, Entra ID P1](Screenshots/07-4-entra-connect-enabled-p1.png) |
| Password hash sync | [Synced user signing in to My Account with the on-prem password](Screenshots/07-4-myaccount-dkim-signin-password-hash-sync.png) |
| Hybrid offboarding | [User removed after leaver script + sync](Screenshots/07-4-entra-users-after-leaver-sync.png) · [Leaver in Entra Deleted users (30-day restore)](Screenshots/07-4-entra-deleted-users-thorvat.png) |
| Sync health | [Full sync cycle, all steps successful](Screenshots/07-5-sync01-full-sync-all-success.png) |
| Self-service password reset | [Authenticator registered for a pilot user](Screenshots/07-5-mysignins-lnovak-authenticator-registered.png) · [Password reset completed in the cloud](Screenshots/07-5-sspr-lnovak-password-reset-success.png) |
| Conditional Access MFA | [Number-matching MFA prompt](Screenshots/07-5-dkim-mfa-number-match-prompt.png) · [Sign-in logs: Conditional Access success, MFA required](Screenshots/07-5-entra-dkim-signin-logs-ca-mfa.png) |
| SAML single sign-on | [Claims received by the app, including MFA](Screenshots/07-6-iamshowcase-saml-claims-jwalker.png) · [Issuer, audience restriction, SHA-256 signature](Screenshots/07-6-iamshowcase-saml-issuer-audience.png) · [Unassigned user refused (AADSTS50105)](Screenshots/07-6-entra-saml-dkim-blocked-aadsts50105.png) |

---

## Environment

| Component | Details |
|---|---|
| Hypervisor | Oracle VirtualBox 7.2 on a Windows 11 laptop (32 GB RAM, SSD) |
| Lab network | VirtualBox NAT Network `IAMLab`, `10.10.10.0/24`, VirtualBox DHCP disabled |
| **DC01** | Windows Server 2025 Standard (Evaluation, Desktop Experience). 4 vCPU, 6 GB RAM. Static IP `10.10.10.10`. Roles: AD DS, DNS, DHCP |
| **CLIENT01** | Windows 11 Enterprise (Evaluation). 4 vCPU, 8 GB RAM, TPM 2.0 + Secure Boot. DHCP address from DC01 |
| **SYNC01** | Windows Server 2025 Standard (Evaluation, Desktop Experience). 2 vCPU, 4 GB RAM. Static IP `10.10.10.20`. Runs Microsoft Entra Connect Sync |
| Cloud tenant | Microsoft 365 Business Premium trial (`iamlabcorp.onmicrosoft.com`), which includes Microsoft Entra ID P1 |
| Test SaaS app | IAMShowcase (third-party SAML 2.0 test service provider), integrated as a non-gallery enterprise application |
| Domain | `iamlab.internal` (NetBIOS `IAMLAB`), forest/domain functional level Windows Server 2025 |

---

## Architecture

```mermaid
flowchart LR
    subgraph Host["Windows 11 host (VirtualBox)"]
        subgraph NAT["NAT Network: IAMLab 10.10.10.0/24"]
            GW["NAT gateway<br/>10.10.10.1"]
            DC["DC01<br/>10.10.10.10<br/>AD DS · DNS · DHCP"]
            CL["CLIENT01<br/>10.10.10.100 (DHCP)<br/>Windows 11 Enterprise"]
            SY["SYNC01<br/>10.10.10.20<br/>Entra Connect Sync"]
        end
    end
    CL -- "DNS, Kerberos, LDAP, SMB" --> DC
    SY -- "LDAP read (Corp/Users, Corp/Groups)" --> DC
    DC -- "DNS forwarder 1.1.1.1" --> GW
    SY -- "HTTPS (users, groups, password hashes)" --> GW
    GW --> Entra["Microsoft Entra ID<br/>iamlabcorp.onmicrosoft.com<br/>Conditional Access · SSPR"]
    Entra -. "password writeback" .-> SY
    Entra -- "SAML 2.0 assertion" --> App["IAMShowcase<br/>(SAML test app)"]
```

### OU structure
```
iamlab.internal
└── Corp
    ├── Users
    │   ├── HR
    │   ├── Finance
    │   ├── IT
    │   └── Sales
    ├── Groups
    │   ├── Role Groups        (Global)
    │   └── Resource Groups    (Domain Local)
    ├── Computers
    │   ├── Workstations       (redircmp target for new computers)
    │   └── Servers            (SYNC01; kept out of workstation GPOs)
    ├── Admins                 (privileged accounts, e.g. adm-mreed)
    ├── Service Accounts
    └── Disabled               (leavers)
```

OUs are used for **Group Policy targeting and delegation**. Groups are used for **access**.

---

## Build phases

| Phase | Summary |
|---|---|
| **1. Prep** | VirtualBox install, NAT Network with DHCP disabled, evaluation ISOs |
| **2. DC build** | Server 2025 install, Guest Additions, static IP, rename to DC01, activation, snapshot |
| **3. AD forest** | AD DS promotion (`iamlab.internal`), DC DNS pointed to itself, forwarder to 1.1.1.1, reverse lookup zone |
| **4. Client** | DHCP role (authorized in AD, scope `.100–.200`), Windows 11 client built and joined to the domain |
| **5. IAM core** | OU design, 12 users across 4 departments with titles and managers, AGDLP groups, role-based file shares with Access-Based Enumeration, helpdesk delegation, JML automation |
| **6. Policy & auditing** | Domain password/lockout policy, fine-grained password policy for admins, workstation and user GPOs, Advanced Audit Policy, investigation report |
| **7. Hybrid identity** | Built SYNC01 as a domain-joined member server; registered the tenant's `onmicrosoft.com` domain as a UPN suffix and moved employee UPNs to it; installed Microsoft Entra Connect Sync (custom install, OU filtering, password hash sync, password writeback) and tested cloud sign-in and cloud offboarding. Licensed users with Microsoft 365 Business Premium (Entra ID P1); enabled SSPR with writeback for a pilot group; replaced security defaults with Conditional Access (MFA for all users, block legacy authentication, break-glass exclusion); integrated a SAML 2.0 application restricted to one group. |

Snapshots were taken after every working step so any change could be rolled back.

---

## Access model (AGDLP)

```mermaid
flowchart LR
    A["Accounts<br/>(e.g. Daniel Kim)"] --> G["Global role groups<br/>GG-HR-Staff · GG-Finance-Staff<br/>GG-IT-Staff · GG-Sales-Staff<br/>GG-Managers · GG-Helpdesk"]
    G --> DL["Domain Local resource groups<br/>DL-Share-HR-Modify<br/>DL-Share-Finance-Modify / -Read<br/>DL-Share-Sales-Modify<br/>DL-Share-Public-Read"]
    DL --> P["NTFS permissions<br/>on \\DC01\HR, Finance, Sales, Public"]
```

| Share | Modify | Read |
|---|---|---|
| HR | GG-HR-Staff | — |
| Finance | GG-Finance-Staff | **GG-Managers** (managers can view budgets, not edit) |
| Sales | GG-Sales-Staff | — |
| Public | — | All department groups |

**Tested from CLIENT01:**
- An HR user sees only HR and Public. Finance and Sales are hidden by Access-Based Enumeration, and direct access is denied.
- The Sales Manager can open the Finance budget (through GG-Managers) but cannot save changes.
- A user moved from Sales to Finance loses the Sales share and gains Finance after signing in again.

---

## Cloud access model (Phase 7)

**Conditional Access policies** (created from Microsoft templates, validated in Report-only and with the What If tool, then switched On)

| Policy | Users | Excluded | Resources | Control |
|---|---|---|---|---|
| Require multifactor authentication for all users | All users | Emergency access account; Directory Synchronization Accounts role | All resources | Require MFA |
| Block legacy authentication | All users | Emergency access account; Directory Synchronization Accounts role | All resources (legacy clients) | Block |

**Self-service password reset**

| Setting | Value |
|---|---|
| Scope | Pilot group: GG-Finance-Staff |
| Methods | Microsoft Authenticator (managed in the Authentication methods policy); security questions disabled |
| Methods required | 1 (lab; production would use 2) |
| Writeback | Enabled. Connector account delegated reset/unlock on Corp\Users only |

**Enterprise application: IAMShowcase (SAML 2.0)**

| Setting | Value |
|---|---|
| Type | Non-gallery application |
| Identifier (Entity ID) | `IAMShowcase` |
| Reply URL (ACS) | `https://sptest.iamshowcase.com/acs` |
| Assignment required | Yes |
| Assigned to | GG-Sales-Staff (synced from on-prem AD) |
| Result | Sales user receives a signed SAML assertion (with MFA recorded in the authentication method claim); HR user is refused with AADSTS50105 |

---

## Scripts

Scripts are listed in **run order**. Passwords are always prompted with `Read-Host -AsSecureString` and never stored in code.

| Order | Script | Purpose |
|---|---|---|
| 1 | [`0b. Install-ADForest.ps1`](0b.%20Install-ADForest.ps1) | Installs AD DS and promotes DC01 into a new forest. Post-reboot DNS config included |
| 2 | [`0a. configure dhcp.ps1`](0a.%20configure%20dhcp.ps1) | Installs DHCP, authorizes it in AD, creates the client scope and options |
| 3 | [`1. Lab OUs.ps1`](1.%20Lab%20OUs.ps1) | Builds the OU structure, moves CLIENT01, redirects new computers to Workstations |
| 4 | [`2. Lab Users.ps1`](2.%20Lab%20Users.ps1) | Bulk-creates 12 users from inline CSV with department, title, manager |
| 5 | [`3. Lab Groups.ps1`](3.%20Lab%20Groups.ps1) | Creates AGDLP role/resource groups and nests them, populated from the Department attribute |
| 6 | [`4. Lab Shares.ps1`](4.%20Lab%20Shares.ps1) | Creates folders, sets NTFS permissions with `icacls`, publishes SMB shares with ABE |
| 7 | [`5. Helpdesk Delegation.ps1`](5.%20Helpdesk%20Delegation.ps1) | Creates `adm-mreed`, delegates reset / force-change / unlock on Corp\Users with `dsacls` |
| 8 | [`6a. New-Joiner.ps1`](6a.%20New-Joiner.ps1) | **Joiner:** onboards a new hire with birthright access |
| 9 | [`6b. Move-Employee.ps1`](6b.%20Move-Employee.ps1) | **Mover:** removes old role access, grants new, updates attributes and OU |
| 10 | [`6c. Remove-Leaver.ps1`](6c.%20Remove-Leaver.ps1) | **Leaver:** disable, scramble password, strip groups, stamp, move, write audit record |
| 11 | [`7a. Password Policies.ps1`](7a.%20Password%20Policies.ps1) | Domain password/lockout policy and the PSO-Admins fine-grained policy |
| 12 | [`7b. Workstation GPOs.ps1`](7b.%20Workstation%20GPOs.ps1) | Workstation security baseline GPO and user Control Panel restriction GPO |
| 13 | [`7c. Audit Report.ps1`](7c.%20Audit%20Report.ps1) | Identity event report from the DC Security log (`-Hours` parameter) |
| 14 | [`8a. Cloud UPN Suffix.ps1`](8a.%20Cloud%20UPN%20Suffix.ps1) | Adds the tenant's verified domain as a UPN suffix and moves employee UPNs to it |
| 15 | [`8b. Password Writeback Permissions.ps1`](8b.%20Password%20Writeback%20Permissions.ps1) | Delegates password reset/unlock to the Entra Connect connector account, scoped to Corp\Users |

Phase 7's cloud configuration (licensing, SSPR, Conditional Access, enterprise application) was done in the Microsoft Entra and Microsoft 365 admin centers and is documented in [Cloud access model](#cloud-access-model-phase-7).

Example usage:
```powershell
& ".\6a. New-Joiner.ps1" -FirstName Nina -LastName Fischer -Department Finance -Title "Financial Analyst" -Manager rchen
& ".\6b. Move-Employee.ps1" -Identity skowalski -NewDepartment Finance -NewTitle "Financial Analyst" -NewManager rchen
& ".\6c. Remove-Leaver.ps1" -Identity bortiz -Reason "Resigned"
& ".\7c. Audit Report.ps1" -Hours 24
```

---

## Key design decisions

- **`.internal` for the domain name.** It is reserved by ICANN for private use, so it can never collide with a public domain. `.local` conflicts with multicast DNS. In production the preferred choice is a subdomain of an owned domain (e.g. `ad.company.com`).
- **Share permissions broad, NTFS permissions tight.** Shares grant Authenticated Users "Change"; NTFS does the real control through Domain Local groups, so permissions live in one place.
- **Access-Based Enumeration** so users don't even see folders they can't open.
- **Separate admin accounts.** Daily work as `mreed`, admin work as `adm-mreed`. A phished daily account does not hand over admin rights.
- **Delegation scoped to Corp\Users.** Helpdesk cannot reset accounts in Admins or the built-in Administrator, which blocks a common privilege-escalation path.
- **Disable, don't delete, leavers.** Keeps the audit trail and file ownership, and allows rehire. Deletion would follow a retention period.
- **No forced password expiry.** Follows NIST SP 800-63B: length, history, and lockout instead of 90-day rotation that pushes users to predictable patterns.
- **Stricter policy for admins** via a fine-grained password policy (applies to users or global groups, not OUs).
- **Entra Connect on a dedicated member server**, not the domain controller, in its own Servers OU.
- **Password hash sync, without Seamless SSO.** Cloud sign-in keeps working if on-prem is down. Seamless SSO was skipped because modern joined devices get SSO through the Primary Refresh Token, and Seamless SSO adds a Kerberos key that must be rotated.
- **Sync scope limited to Corp\Users and Corp\Groups.** On-prem admin accounts and the built-in Administrator are never synced; cloud administration uses a separate cloud-only account. This keeps a compromise on one side from carrying over to the other.
- **Leavers fall out of sync scope.** Moving a leaver to the Disabled OU removes the cloud account (soft-deleted, restorable for 30 days). Keeping Disabled in scope to leave cloud accounts disabled instead is an equally valid design.
- **UPN suffix fixed before syncing.** `.internal` can't be verified in Entra, so employees were moved to the tenant's `onmicrosoft.com` suffix. In production this would be the company's email domain.
- **SSPR piloted to one group first,** the way production rollouts are staged. Security questions disabled: their answers are often discoverable.
- **Conditional Access changes staged safely.** Policies created in Report-only, checked with the What If tool for a standard user, an admin and the break-glass account, then switched On.
- **Cloud-only break-glass account,** excluded from Conditional Access so the tenant can't be locked out, and independent of on-prem AD and sync. Regular admins are *not* excluded: they need MFA most.
- **Directory Synchronization Accounts role excluded** from Conditional Access so the sync service isn't challenged for MFA it can't perform.
- **App access controlled by group assignment.** "Assignment required" is on, and access is granted to a synced role group, so the JML scripts on-prem also control who can use the app.
- **Non-gallery SAML app.** Integrating an app that isn't in Microsoft's catalog is the more general skill: exchanging entity ID, ACS URL, metadata and signing certificate by hand.
- **Host security kept on.** VirtualBox runs on top of Hyper-V because Windows Memory Integrity is enabled. I chose to keep that protection on my personal machine and mitigated the slower, less stable VMs with more RAM, fewer background tools, and frequent snapshots.

---

## Troubleshooting log

**Identity, directory and cloud**

| Problem | Cause | Fix |
|---|---|---|
| Entra connector Delta Import kept returning `stopped-server-down` | Connector left in a bad state after SYNC01 started without DNS | Ruled out Conditional Access (still failed in Report-only) and the Server 2025 large-group sync issue (not applicable). Restarted SYNC01 with DC01 up and ran an Initial (full) sync cycle: all steps succeeded |
| Same-day SSPR would be refused after an admin reset | Writeback enforces on-prem policy, including the 1-day minimum password age | Temporarily set MinPasswordAge to 0 for the test, then restored it |
| SSPR page: "No agents capable of password writeback" | Writeback not enabled on the Entra Connect server | Re-ran Entra Connect → Customize synchronization options → enabled Password writeback; confirmed with `Get-ADSyncAADPasswordResetConfiguration` |
| `Set-ADSyncPasswordWritebackPermissions` failed: dsacls.exe not found | AD DS command-line tools not installed on SYNC01 | Installed `RSAT-ADDS-Tools`, reran the cmdlet |
| Sync failed: "remote name could not be resolved: login.microsoftonline.com" | DC01, SYNC01's only DNS server, was powered off | Boot order: DC01 first, then member servers. Did not add a public DNS server to the member server |
| `gpresult` as a standard user didn't show the computer GPO | Standard users can't read computer-scope RSoP data | Ran `gpresult /r /scope computer` from an elevated admin session |
| Domain sign-in failed after join | Unclear whether the join succeeded | Signed in as `.\localadmin`, confirmed membership with `Get-CimInstance Win32_ComputerSystem`, then signed in with the full `IAMLAB\Administrator` name |
| Group license assignment not available in the Entra portal | License management moved to the Microsoft 365 admin center; Graph PowerShell attempt failed on the host | Assigned licenses directly to users in the M365 admin center. Group-based licensing remains on the roadmap |
| Entra portal showed one user and "Entra Connect disabled" | Browser was signed in to a personal account's default directory, not the lab tenant | Signed in as the tenant admin; created a dedicated Edge profile for lab work |
| SAML Toolkit test site returned "403 – web app is stopped" | Third-party test site offline | Built a non-gallery enterprise application against the IAMShowcase SAML test service provider instead |
| Entra Connect listed the tenant UPN suffix as "Not Added" | Wizard labeling for the tenant's initial `onmicrosoft.com` domain | Confirmed the suffix matched exactly; continued. Users receive the same `onmicrosoft.com` UPN either way |
| Sign-in logs showed "Interrupted" with error 50140 | The "Stay signed in?" prompt, not a failure | Each interrupted entry is followed by a successful one |
| Test user's initial password rejected | Password typed into a hidden prompt days earlier didn't match | Admin reset on-prem; password hash sync delivered it to the cloud in about 2 minutes |
| SYNC01: DNS requests to DC01 timing out | DC01's DNS not answering at the time | Isolated with `ping` and targeted `nslookup`, checked DC01 health and the DNS service, retested until clean. Also added the missing PTR record for DC01 |
| DC froze in the Server Manager DHCP post-install wizard | Server Manager hang under heavy virtualization load | Reset the VM, finished DHCP configuration in PowerShell, cleared the flag via registry, disabled Server Manager auto-start |
| `nslookup` returned "Non-existent domain" | Typo in the query (`iamlab.interval`) | Verified the real name with `Get-ADDomain` before deciding whether to rebuild |
| `nslookup` showed "Server: UnKnown, Address ::1" | No reverse record for the IPv6 loopback | Cosmetic only. Created a reverse lookup zone for 10.10.10.0/24 as good practice |
| Sign-in logs empty right after testing | Normal reporting delay (5–15 minutes) | Waited and refreshed |

**Lab environment and tooling**

| Problem | Cause | Fix |
|---|---|---|
| VM reported "no bootable device" | Missed the short EFI "press any key to boot from CD" window | Pressed a key immediately at boot; confirmed optical drive first in boot order |
| Black screen after Windows Server install | Graphics settings (3D acceleration) | Switched to VBoxSVGA, 128 MB video memory, 3D acceleration off |
| Promotion reboot appeared hung | Long first boot of a new DC under Hyper-V | Checked disk activity, then forced restart. Snapshot available as a fallback |
| Recurring VM freezes (green turtle icon) | VirtualBox running on the Hyper-V platform because Memory Integrity is on | Kept Memory Integrity enabled. Raised DC RAM to 6 GB, reduced background load, snapshotted after each step |
| Script wouldn't run | File name contains spaces | Called it with the call operator: `& "C:\path\6a. New-Joiner.ps1"` |
| Saved script was actually `.ps1.txt` | Notepad default plus hidden file extensions | Saved as "All files", enabled "File name extensions" in Explorer |
| Azure free account: "not eligible" | Free-offer eligibility checks (one free account per person, based on identity details) | Used a Microsoft 365 Business Premium trial instead, which creates its own tenant and includes Entra ID P1. Turned off recurring billing immediately |
| Microsoft sign-up stalled on "Google Password Manager can't be reached" | Chrome intercepting a passkey prompt | Completed sign-up in Edge |
| Sign-in failed with "state mismatch" | Conflicting cookies from the previous account session | Fresh InPrivate session |
| SYNC01: "Destination host unreachable" from its own IP | New VM's adapter defaulted to NAT instead of NAT Network | Reattached the adapter to the `IAMLab` NAT Network |

---

## Lab vs. production

This is a learning environment, and some choices would differ in production:
- **Single domain controller.** Production needs at least two for redundancy.
- **File shares on the DC.** Production would use a dedicated member file server.
- **Evaluation licenses** (Server 180 days, Windows 11 90 days).
- **Built-in Administrator used for setup.** Production would use named admin accounts, tiered administration, and a PAM solution.
- **No backup strategy.** Production would back up AD (system state) and test restores.
- **No MFA for on-prem sign-ins** (e.g. to CLIENT01). MFA is enforced for cloud sign-ins through Conditional Access.
- **Single sync server.** Production would add a second Entra Connect server in staging mode for failover.
- **Trial tenant** using the `onmicrosoft.com` domain rather than a verified company domain.
- **One break-glass account using Authenticator.** Production guidance is two emergency access accounts with phishing-resistant MFA (FIDO2 security keys), plus alerting on any sign-in by them.
- **SSPR requires one method.** Production would require two.
- **Licenses assigned directly** rather than by group.
- **Third-party SAML test service provider.** Only fictional lab identities were sent to it.

---

## Roadmap

**Phase 7: Hybrid identity with Microsoft Entra ID** *(complete)*
- [x] Member server for Microsoft Entra Connect (not on the DC)
- [x] Add a routable UPN suffix (`.internal` cannot be used for cloud sign-in)
- [x] Sync users and groups from on-prem AD to Entra ID, scoped by OU
- [x] Test password hash sync and hybrid offboarding
- [x] Microsoft 365 Business Premium licensing (Entra ID P1)
- [x] Self-service password reset (SSPR) with password writeback
- [x] Conditional Access: MFA for all users, block legacy authentication, break-glass account
- [x] SAML single sign-on to an enterprise application, restricted by group assignment

**Next**
- [ ] Group-based licensing via Microsoft Graph PowerShell, tied to the department role groups

**Later ideas**
- Privileged Identity Management (just-in-time admin roles) and access reviews (Entra ID P2)
- Microsoft Entra Cloud Sync as an alternative to Connect Sync
- A second IAM platform (Okta developer tenant)
- Group Managed Service Account (gMSA) in the Service Accounts OU

---

## About me

**Joshua Hoback**: U.S. Army veteran and journeyman electrician, changing careers into identity and access management.

The trades taught me to work from a plan, follow code, test before calling a job done, and document what I built so the next person can maintain it. I brought the same approach to this lab: every phase was built step by step, verified, and written up, including what went wrong and how I fixed it.

**Certifications**
- CompTIA Security+ (SY0-701), November 2026
- Google Cybersecurity Professional Certificate (Coursera)
- *In progress:* Microsoft SC-900 (Security, Compliance, and Identity Fundamentals)

**Contact:** [linkedin.com/in/joshua-hoback](https://www.linkedin.com/in/joshua-hoback/)
