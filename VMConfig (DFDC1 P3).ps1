$ADRoot = (Get-ADDomain).DistinguishedName
$FQDN = (Get-ADDomain).DNSRoot
Set-DnsServerForwarder -IPAddress "8.8.8.8", "8.8.4.4" -PassThru

#Store a password for users
[string]$DSRMPassword = 'HolyShitThisIsADumpsterFire!'
# Convert to SecureString
[securestring]$UserPassword = ConvertTo-SecureString $DSRMPassword -AsPlainText -Force

$User = "Break.Glass"

New-ADUser -SamAccountName $User -Name $User -UserPrincipalName "$User@$FQDN" -AccountPassword $UserPassword -Enabled $true -Description "Backup Ent Admin" -PasswordNeverExpires $true
Add-ADGroupMember -Identity "Enterprise Admins" -Members "$User"
Add-ADGroupMember -Identity "Domain Admins" -Members "$User"
Add-ADGroupMember -Identity "Schema Admins" -Members "$User"
Add-ADGroupMember -Identity "Administrators" -Members "$User"

New-ADOrganizationalUnit -Name "PlaceHolder" -Path "$ADRoot"
New-ADGroup "Server Admins" -GroupScope Universal -GroupCategory Security -Path "ou=PlaceHolder,$ADRoot"
New-ADGroup "Servers" -GroupScope Universal -GroupCategory Security -Path "ou=PlaceHolder,$ADRoot"
New-ADGroup "Staging" -GroupScope Universal -GroupCategory Security -Path "ou=PlaceHolder,$ADRoot"
New-ADGroup "CommandGroup" -GroupScope Universal -GroupCategory Security -Path "ou=PlaceHolder,$ADRoot"
New-ADComputer -Name "DF-Client" -SAMAccountName "DF-Client" -DisplayName "DF-Client" -Path "ou=PlaceHolder,$ADRoot"
New-ADComputer -Name "DF-Share" -SAMAccountName "DF-Share" -DisplayName "DF-Share" -Path "ou=PlaceHolder,$ADRoot"
New-ADComputer -Name "DF-Portal" -SAMAccountName "DF-Portal" -DisplayName "DF-Portal" -Path "ou=PlaceHolder,$ADRoot"

#Store a password for users
[string]$DSRMPassword = 'WhenWillItBeBackUp?'
# Convert to SecureString
[securestring]$OtherUserPassword = ConvertTo-SecureString $DSRMPassword -AsPlainText -Force

$OtherUser = "CDR"
New-ADUser -SamAccountName $OtherUser -Name $OtherUser -UserPrincipalName "$OtherUser@$FQDN" -AccountPassword $OtherUserPassword -Enabled $true -Description "Just make it work" -PasswordNeverExpires $true -Path "ou=PlaceHolder,$ADRoot"
Add-ADGroupMember -Identity "CommandGroup" -Members "$OtherUser"
Set-ADUser -Identity "CDR" -HomeDrive "I:" -HomeDirectory "\\DF-Share\Share"

#Create the filler users from a CSV
$Users = Import-Csv -Path "C:\Users.csv"
ForEach($User in $Users)
{
$SamAccountName = $User.FirstName + '.' + $User.LastName
$UPN = $SamAccountName + '@' + $FQDN
$DisplayName = $User.FirstName + ' ' + $User.LastName
$Password = (ConvertTo-SecureString $User.Password -AsPlainText -Force)
$Description = $User.Description
$OU = $User.OU
$Path = "ou=$OU,$ADRoot"

New-ADUser -Name $DisplayName -GivenName $User.FirstName -Surname $User.LastName -DisplayName $DisplayName -Path $Path -SamAccountName $SamAccountName -UserPrincipalName $UPN -AccountPassword $Password -Enabled $true -Description $Description
}