#shop.local Ent Admin:
[string]$userName = "DumpsterFire\Break.Glass"
[string]$userPassword = 'HolyShitThisIsADumpsterFire!'
# Convert to SecureString
[securestring]$secStringPassword = ConvertTo-SecureString $userPassword -AsPlainText -Force
[pscredential]$ThirdDomainAdminCredObject = New-Object System.Management.Automation.PSCredential ($userName, $secStringPassword)

# --- #Scenario 1 ---

function Disconnect-NIC 
{
Disconnect-VMNetworkAdapter -VMName "DF-Client" -Name "Network Adapter"
}

#Instructor note: to fix Scenario 1 run:
function Fix-Scenario1
{
Connect-VMNetworkAdapter -VMName "DF-Client" -Name "Network Adapter" -SwitchName "Testing"
#Confirm
Invoke-Command -VMName "DF-Client" {ipconfig /all ; ping DumpsterFire.local} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario1 -Value Disconnect-NIC 


# --- #Scenario 2 ---

function MisConfig-FW 
{
Invoke-Command -VMName "DF-Client" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
Set-NetFirewallProfile -All -Enabled True -DefaultInboundAction Block -DefaultOutboundAction Block -AllowInboundRules False
New-NetFirewallRule -DisplayName "CPTSobel" -Direction Outbound -Action Block -Profile Any -Enabled True | Out-Null
}
}

#Instrutor note: to fix Scenario 2 run:
function Fix-Scenario2
{
Invoke-Command -VMName "DF-Client" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
Remove-NetFirewallRule -DisplayName "CPTSobel" -ErrorAction SilentlyContinue
Set-NetFirewallProfile -All -Enabled True -DefaultInboundAction Block -DefaultOutboundAction Allow -AllowInboundRules True
}
#Confirm
Invoke-Command -VMName "DF-Client" {ping DumpsterFire.local} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario2 -Value MisConfig-FW


# --- #Scenario 3 ---

function MisConfig-Hosts 
{
Invoke-Command -VMName "DF-Client" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
Add-Content C:\Windows\System32\drivers\etc\hosts -Value "127.0.0.1   DF-Portal"
Add-Content C:\Windows\System32\drivers\etc\hosts -Value "127.0.0.1   DF-Portal.DumpsterFire.local"
} 
}

#Instructor note: to fix Scenario 3 run:
function Fix-Scenario3
{
Invoke-Command -VMName "DF-Client" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
$File = "C:\Windows\System32\drivers\etc\hosts" 
(Get-Content $File) | Where-Object { $_ -notmatch "DF-Portal" } | Set-Content $File
Clear-DnsClientCache
}
#Confirm
Invoke-Command -VMName "DF-Client" {Invoke-WebRequest "DF-Portal" -UseBasicParsing | Select-Object StatusCode, StatusDescription} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario3 -Value MisConfig-Hosts


# --- Scenario 4 ---

function MisConfig-Subnet 
{
Invoke-Command -VMName "DF-Client" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
#Query the current NIC, IPAdress, and PrefixLength, then
#Set-NetIPAddress -InterfaceAlias "<NIC>" -IPAddress "<IP>" -PrefixLength <add or subtract 1 from the current prefix>
$NIC = (Get-NetIPConfiguration).InterfaceAlias
$IP = (Get-NetIPAddress | Where-Object {$_.InterfaceAlias -eq "$NIC"}).IPAddress
$Prefix = (Get-NetIPAddress | Where-Object {$_.InterfaceAlias -eq "$NIC"}).PrefixLength
$ScrewyPrefix = $Prefix + 1
Set-NetIPAddress -InterfaceAlias "$NIC" -IPAddress "$IP" -PrefixLength $ScrewyPrefix
}
}

#Instructor fix
function Fix-Scenario4
{
. .\Config-NIC.ps1
Config-NIC -VMName "DF-Client" -IP "169"
#Confirm
Invoke-Command -VMName "DF-Client" {ping DumpsterFire.local ; ipconfig /all} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario4 -Value MisConfig-Subnet


# --- Scenario 5 ---

function MisConfig-DNSRecord 
{
Invoke-Command -VMName "DF-DC1" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
$Good = Get-DnsServerResourceRecord -ZoneName "DumpsterFire.local" -Name "DF-Portal" -RRType "A"
$ScrewyRecord = $Good.Clone()
$ScrewyRecord.RecordData.IPv4Address = [System.Net.IPAddress]::Parse("192.186.0.165")
Set-DnsServerResourceRecord -NewInputObject $ScrewyRecord -OldInputObject $Good -ZoneName "DumpsterFire.local"
repadmin /syncall /AP
}
}

#Instructor fix
function Fix-Scenario5
{
$TheRealIP = Invoke-Command -VMName "DF-Portal" {(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.InterfaceAlias -notlike "*Loopback*"}).IPAddress} -Credential $ThirdDomainAdminCredObject

Invoke-Command -VMName "DF-DC1" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
Remove-DnsServerResourceRecord -ZoneName "DumpsterFire.local" -Name "DF-Portal" -RRType "A" -Force -ErrorAction SilentlyContinue
Add-DnsServerResourceRecordA -ZoneName "DumpsterFire.local" -Name "DF-Portal" -IPv4Address $using:TheRealIP
repadmin /syncall /AdeP
}

#Confirm
Invoke-Command -VMName "DF-Client" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
Clear-DnsClientCache 
Resolve-DnsName "DF-Portal.DumpsterFire.local" 
Invoke-WebRequest "DF-Portal" -UseBasicParsing | Select-Object StatusCode, StatusDescription
} 
} #Close the function
Set-Alias Run-Scenario5 -Value MisConfig-DNSRecord


# --- Scenario 6 ---

function Disconnect-PDC 
{
Disconnect-VMNetworkAdapter -VMName "DF-DC1" -Name "Network Adapter"
}

#Instructor fix
function Fix-Scenario6
{
Connect-VMNetworkAdapter -VMName "DF-DC1" -Name "Network Adapter" -SwitchName "Testing"
#Confirm
Invoke-Command -VMName "DF-Client" {ping DumpsterFire.local ; ping DF-DC1} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario6 -Value Disconnect-PDC


# --- Scenario 7 ---

function Cause-TrustIssue 
{
Invoke-Command -VMName "DF-Client" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
# Clear cached domain credentials so cached logins cannot bypass the broken trust
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" -Name "CachedLogonsCount" -Value "0" -Type String
Restart-Computer -Force
}
Start-Sleep -Seconds 120
Invoke-Command -VMName "DF-Client" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
# Clear cached domain credentials so cached logins cannot bypass the broken trust
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" -Name "CachedLogonsCount" -Value "10" -Type String
}

Invoke-Command -VMName "DF-DC1" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
$ComputerDN = (Get-ADComputer -Identity "DF-Client").DistinguishedName
$RandomPass = ConvertTo-SecureString ([System.Guid]::NewGuid().ToString() + "Aa1!") -AsPlainText -Force
Set-ADAccountPassword -Identity $ComputerDN -NewPassword $RandomPass -Reset
repadmin /syncall /AdeP
}
}

#Instructor fix
function Fix-Scenario7 
{
$LAPSPassword = Invoke-Command -VMName "DF-DC1" {(Get-LapsADPassword -Identity "DF-Client" -AsPlainText).Password} -Credential $ThirdDomainAdminCredObject
$LAPSUser = Invoke-Command -VMName "DF-DC1" {(Get-LapsADPassword -Identity "DF-Client" -AsPlainText).Account} -Credential $ThirdDomainAdminCredObject

#DF-Client local admin
[string]$userName = ".\$LAPSUser"
[string]$userPassword = "$LAPSPassword"
# Convert to SecureString
[securestring]$secStringPassword = ConvertTo-SecureString "$userPassword" -AsPlainText -Force
[pscredential]$LAPSCredentials = New-Object System.Management.Automation.PSCredential ($userName, $secStringPassword)       

Invoke-Command -VMName "DF-Client" {Test-ComputerSecureChannel -Repair -Credential $using:ThirdDomainAdminCredObject} -Credential $LAPSCredentials
#Confirm
Invoke-Command -VMName "DF-Client" {ping DumpsterFire.local ; ping DF-DC1} -Credential $ThirdDomainAdminCredObject
Write-Host "If DF-Client still can't authenticate to the domain then run Fix-Scenario7 again."
Write-Host "If the seond run still doesn't fix it then manually remove and readd the VM to the domain using the LAPS password."
}
Set-Alias -Name Run-Scenario7 -Value Cause-TrustIssue


# --- Scenario 8 ---

function Cause-IPConflict 
{
. .\Config-NIC.ps1
Config-NIC -VMName "DF-Client" -IP "161"
}

#Instructor fix
function Fix-Scenario8
{
Config-NIC -VMName "DF-Client" -IP "169"
#Confirm
Invoke-Command -VMName "DF-Client" {ipconfig /all ; ping DumpsterFire.local} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario8 -Value Cause-IPConflict


# --- Scenario 9 ---

function Screwup-Account 
{
Invoke-Command -VMName "DF-DC1" {Set-ADUser -Identity "CDR" -SmartcardLogonRequired $true -PasswordNeverExpires $false -ChangePasswordAtLogon $true} -Credential $ThirdDomainAdminCredObject
}

#Instructor fix
function Fix-Scenario9
{
Invoke-Command -VMName "DF-DC1" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
Set-ADUser -Identity "CDR" -SmartcardLogonRequired $false -ChangePasswordAtLogon $false
Set-ADAccountPassword -Identity "CDR" -Reset -NewPassword (ConvertTo-SecureString -AsPlainText 'WhenWillItBeBackUp?' -Force)
} 
#Confirm
Invoke-Command -VMName "DF-DC1" {Get-ADUser "CDR" -Properties * | Select-Object SamAccountName, UserPrincipalName, SmartcardLogonRequired, ChangePasswordAtLogon} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario9 -Value Screwup-Account


# --- Scenario 10 ---

function Screwup-Account2 
{
Invoke-Command -VMName "DF-DC1" {Set-ADUser -Identity "CDR" -SamAccountName "CRD" -UserPrincipalName "CRD@DumpsterFire.local"} -Credential $ThirdDomainAdminCredObject
}

#Instructor fix
function Fix-Scenario10
{
Invoke-Command -VMName "DF-DC1" {Set-ADUser -Identity "CRD" -SamAccountName "CDR" -UserPrincipalName "CDR@DumpsterFire.local"} -Credential $ThirdDomainAdminCredObject
#Confirm
Invoke-Command -VMName "DF-DC1" {Get-ADUser "CDR" -Properties * | Select-Object SamAccountName, UserPrincipalName, SmartcardLogonRequired, ChangePasswordAtLogon} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario10 -Value Screwup-Account2


# --- Scenario 11 ---

function FUBAR-Share 
{
Invoke-Command -VMName "DF-Share" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
$Folder = "C:\Share\Data"
$acl = Get-Acl -Path $Folder
#Disable inheritance ($true) and discard inherited ACEs ($false)
$acl.SetAccessRuleProtection($true, $false)

#Remove all ACEs from the DACL, aka create a blank DACL
$ACEs = (Get-Acl -Path $Folder).Access
ForEach ($ACE in $ACEs) 
{
$acl.RemoveAccessRule($ACE)
}
#Apply the empty DACL to the folder
Set-Acl -Path $Folder -AclObject $acl
}
} #Close the ScriptBlock

#Instructor fix
function Fix-Scenario11
{
Invoke-Command -VMName "DF-Share" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
$ACL = Get-Acl -Path "C:\Share\Data"
#Disable inheritance 
$ACL.SetAccessRuleProtection($true,$false)
#Allow FullControl for Administrators and CommandGroup
$AccessRule1 = New-Object System.Security.AccessControl.FileSystemAccessRule("DumpsterFire\CommandGroup","FullControl","ContainerInherit,ObjectInherit","None","Allow")
$AccessRule2 = New-Object System.Security.AccessControl.FileSystemAccessRule("builtin\Administrators","FullControl","ContainerInherit,ObjectInherit","None","Allow")
#Remove us\Users read rights
$AccessRule3 = New-Object System.Security.AccessControl.FileSystemAccessRule("builtin\Users","Read","Allow")

#Apply the above
$ACL.SetAccessRule($AccessRule1)
$ACL.SetAccessRule($AccessRule2)
$ACL.RemoveAccessRule($AccessRule3)
$ACL | Set-Acl -Path "C:\Share\Data"
}
}
Set-Alias -Name Run-Scenario11 -Value FUBAR-Share


# --- Scenario 12 ---

function Remove-CDR 
{
Invoke-Command -VMName "DF-DC1" {$ConfirmPreference = 'None' ; Remove-ADGroupMember -Identity "CommandGroup" -Members "CDR" -Confirm:$false} -Credential $ThirdDomainAdminCredObject
}

function Fix-Scenario12
{
Invoke-Command -VMName "DF-DC1" {Add-ADGroupMember -Identity "CommandGroup" -Members "CDR"} -Credential $ThirdDomainAdminCredObject
#Confirm
Invoke-Command -VMName "DF-DC1" {Get-ADGroupMember -Identity "CommandGroup"} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario12 -Value Remove-CDR


# --- Scenario 13 ---

function Stop-IIS 
{
Invoke-Command -VMName "DF-Portal" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
Stop-Service -Name "W3SVC" -Force
Set-Service -Name "W3SVC" -StartupType Disabled
}
}

#Instructor fix
function Fix-Scenario13
{
Invoke-Command -VMName "DF-Portal" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
Start-Service -Name "W3SVC"
Set-Service -Name "W3SVC" -StartupType Automatic
}
#Confirm
Invoke-Command -VMName "DF-Client" {Invoke-WebRequest "DF-Portal" -UseBasicParsing | Select-Object StatusCode, StatusDescription} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario13 -Value Stop-IIS


# --- Scenario 14 ---

function Screwup-DNS 
{
Invoke-Command -VMName "DF-Client" {$NIC = (Get-NetAdapter).InterfaceAlias ; Set-DNSClientServerAddress -InterfaceAlias $NIC -ServerAddresses "8.8.8.8"} -Credential $ThirdDomainAdminCredObject
}

function Fix-Scenario14
{
. .\Config-NIC.ps1
Config-NIC -VMName "DF-Client" -IP "169"
#Confirm
Invoke-Command -VMName "DF-Client" {ipconfig /all ; ping DumpsterFire.local} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario14 -Value Screwup-DNS


# --- Scenario 15 ---

function Expire-Account 
{
Invoke-Command -VMName "DF-DC1" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
$Yesterday = (Get-Date).AddDays(-1)
Set-ADUser "CDR" -AccountExpirationDate $Yesterday
} 
}

function Fix-Scenario15
{
Invoke-Command -VMName "DF-DC1" {Clear-ADAccountExpiration -Identity "CDR"} -Credential $ThirdDomainAdminCredObject
#Confirm
Invoke-Command -VMName "DF-DC1" {Get-ADUser "CDR" -Properties * | Select-Object SamAccountName, UserPrincipalName, AccountExpiration} -Credential $ThirdDomainAdminCredObject
}
Set-Alias -Name Run-Scenario15 -Value Expire-Account
