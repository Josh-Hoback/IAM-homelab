$pw = Read-Host "Initial password for new users" -AsSecureString
$corp = "OU=Corp,DC=iamlab,DC=internal"
$users = @"
GivenName,Surname,Sam,Dept,Title,Manager
Maria,Lopez,mlopez,HR,HR Manager,
Daniel,Kim,dkim,HR,HR Specialist,mlopez
Aisha,Patel,apatel,HR,Recruiter,mlopez
Robert,Chen,rchen,Finance,Finance Manager,
Laura,Novak,lnovak,Finance,Accountant,rchen
Tomas,Horvat,thorvat,Finance,Payroll Specialist,rchen
Elena,Petrova,epetrova,IT,IT Manager,
Marcus,Reed,mreed,IT,Helpdesk Technician,epetrova
Priya,Shah,pshah,IT,Systems Administrator,epetrova
James,Walker,jwalker,Sales,Sales Manager,
Sofia,Kowalski,skowalski,Sales,Account Executive,jwalker
Ben,Ortiz,bortiz,Sales,Sales Representative,jwalker
"@ | ConvertFrom-Csv

foreach ($u in $users) {
  New-ADUser -Name "$($u.GivenName) $($u.Surname)" -GivenName $u.GivenName -Surname $u.Surname `
    -DisplayName "$($u.GivenName) $($u.Surname)" -SamAccountName $u.Sam `
    -UserPrincipalName "$($u.Sam)@iamlab.internal" -Department $u.Dept -Title $u.Title `
    -Company "IAMLab Corp" -Path "OU=$($u.Dept),OU=Users,$corp" `
    -AccountPassword $pw -ChangePasswordAtLogon $true -Enabled $true
}

foreach ($u in $users | Where-Object Manager) { Set-ADUser $u.Sam -Manager $u.Manager }