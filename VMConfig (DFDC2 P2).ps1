#https://learn.microsoft.com/en-us/powershell/module/addsdeployment/install-addsdomaincontroller?view=windowsserver2025-ps

#shop.local Ent Admin:
[string]$userName = "DumpsterFire\Break.Glass"
[string]$userPassword = 'HolyShitThisIsADumpsterFire!'
# Convert to SecureString
[securestring]$secStringPassword = ConvertTo-SecureString $userPassword -AsPlainText -Force
[pscredential]$ThirdDomainAdminCredObject = New-Object System.Management.Automation.PSCredential ($userName, $secStringPassword)

Install-WindowsFeature AD-Domain-Services -IncludeManagementTools

#Store a password for DSRM
[string]$DSRMPassword = 'IfThisIsNeededThenItsBad!'
# Convert to SecureString
[securestring]$SecureStringPassword = ConvertTo-SecureString $DSRMPassword -AsPlainText -Force

#Create New Forest, add Domain Controller
$DomainName = "DumpsterFire.local"
$NetBIOSName = "DumpsterFire"
Install-ADDSDomainController `
-Credential $ThirdDomainAdminCredObject `
-DatabasePath "C:\Windows\NTDS" `
-DomainName $DomainName `
-InstallDns:$true `
-LogPath "C:\Windows\NTDS" `
-NoRebootOnCompletion:$false `
-SysvolPath "C:\Windows\SYSVOL" `
-Force:$true `
-SafeModeAdministratorPassword $SecureStringPassword