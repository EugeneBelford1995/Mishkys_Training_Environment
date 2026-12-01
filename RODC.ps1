Invoke-Command -VMName "Shop-RODC" -Credential $ThirdDomainAdminCredObject -ScriptBlock {

Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools -ErrorAction Stop

#shop.local Ent Admin:
[string]$userName = "shop\Break.Glass"
[string]$userPassword = 'SuperDuperExtraSafeDomainPassword12!@'
# Convert to SecureString
[securestring]$secStringPassword = ConvertTo-SecureString $userPassword -AsPlainText -Force
[pscredential]$ThirdDomainAdminCredObject = New-Object System.Management.Automation.PSCredential ($userName, $secStringPassword)

#Store a password for DSRM
[string]$DSRMPassword = 'P@$$w0rd'
# Convert to SecureString
[securestring]$SecureStringPassword = ConvertTo-SecureString $DSRMPassword -AsPlainText -Force

#Add RODC to an existing domain
Install-ADDSDomainController `
-Credential $ThirdDomainAdminCredObject `
-DomainName "shop.local" `
-ReadOnlyReplica `
-InstallDns:$true `
-SiteName "Default-First-Site-Name" `
-ReplicationSourceDC "Shop-DC.shop.local" `
-DatabasePath "C:\Windows\NTDS" `
-SYSVOLPath "C:\Windows\SYSVOL" `
-LogPath "C:\Windows\NTDS" `
-NoRebootOnCompletion:$false `
-Force:$true `
-SafeModeAdministratorPassword $SecureStringPassword `
-DelegatedAdministratorAccountName "shop\Dan"

}