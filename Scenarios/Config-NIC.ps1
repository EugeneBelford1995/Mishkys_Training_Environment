#shop.local Ent Admin:
[string]$userName = "DumpsterFire\Break.Glass"
[string]$userPassword = 'HolyShitThisIsADumpsterFire!'
# Convert to SecureString
[securestring]$secStringPassword = ConvertTo-SecureString $userPassword -AsPlainText -Force
[pscredential]$ThirdDomainAdminCredObject = New-Object System.Management.Automation.PSCredential ($userName, $secStringPassword)

#VM's initial local admin:
[string]$userName = "Changeme\Administrator"
[string]$userPassword = 'SuperSecureLocalPassword123!@#'
# Convert to SecureString
[securestring]$secStringPassword = ConvertTo-SecureString $userPassword -AsPlainText -Force
[pscredential]$InitialCredObject = New-Object System.Management.Automation.PSCredential ($userName, $secStringPassword)

#Get the IP scheme, GW, & CIDR from Shop-DC. Shop-DC got it's config from DHCP and then changed its own last octet to 150
$NIC = Invoke-Command -VMName "DF-DC1" {(Get-NetIPConfiguration).InterfaceAlias} -Credential $ThirdDomainAdminCredObject
$DC_GW = Invoke-Command -VMName "DF-DC1" {(Get-NetIPConfiguration -InterfaceAlias (Get-NetAdapter).InterfaceAlias).IPv4DefaultGateway.NextHop} -Credential $ThirdDomainAdminCredObject
$DC_IP = Invoke-Command -VMName "DF-DC1" {(Get-NetIPAddress | Where-Object {$_.InterfaceAlias -eq "$using:NIC"}).IPAddress} -Credential $ThirdDomainAdminCredObject
#$DC_Prefix = Invoke-Command -VMName "Shop-DC" {(Get-NetIPAddress | Where-Object {$_.IPAddress -like "*172*"}).PrefixLength} -Credential $ThirdDomainAdminCredObject
$DC_Prefix = Invoke-Command -VMName "DF-DC1" {(Get-NetIPAddress | Where-Object {$_.InterfaceAlias -eq "$using:NIC"}).PrefixLength} -Credential $ThirdDomainAdminCredObject
$FirstOctet =  $DC_IP.Split("\.")[0]
$SecondOctet = $DC_IP.Split("\.")[1]
$ThirdOctet = $DC_IP.Split("\.")[2]
$NetworkPortion = "$FirstOctet.$SecondOctet.$ThirdOctet"
$Gateway = $DC_GW
#$NIC = (Get-NetAdapter).InterfaceAlias

Function Config-NIC
{
    Param
    (
    [Parameter(Mandatory=$true, Position=0)]
    [string] $VMName,
    [Parameter(Mandatory=$true, Position=1)]
    [string] $IP
    )
$IP = "$NetworkPortion.$IP"

#This is here for de-bugging purposes, feel free to remove it once everything is tested & verified
Write-Host "Configuring $VMName to use IP $IP, Gateway $Gateway, and Prefix $DC_Prefix"

#Set IPv4 address, gateway, & DNS servers
Invoke-Command -VMName "$VMName" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
$NIC = (Get-NetAdapter).InterfaceAlias 
Disable-NetAdapterBinding -InterfaceAlias $NIC -ComponentID ms_tcpip6
Remove-NetIPAddress -InterfaceAlias $NIC -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
Remove-NetRoute -InterfaceAlias $NIC -DestinationPrefix "0.0.0.0/0" -Confirm:$false -ErrorAction SilentlyContinue
New-NetIPAddress -InterfaceAlias $NIC -AddressFamily IPv4 -IPAddress $using:IP -PrefixLength $using:DC_Prefix -DefaultGateway $using:Gateway
Start-Sleep -Seconds 30
Set-DNSClientServerAddress -InterfaceAlias $NIC -ServerAddresses ("$using:NetworkPortion.160", "$using:NetworkPortion.161")
}
} #Close Config-NIC function