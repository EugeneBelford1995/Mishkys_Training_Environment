Set-Location "C:\VM_Stuff_Share\Training_Environment"

. .\Create-VM.ps1
Create-VM -VMName "DF-DC1"
Create-VM -VMName "DF-DC2"
Create-VM -VMName "DF-Share"
Create-VM -VMName "DF-Portal"
Create-VM -VMName "DF-Client"
Write-Host "Please wait, the VMs are booting up."
Start-Sleep -Seconds 180

#VM's initial local admin:
[string]$userName = ".\Administrator"
[string]$userPassword = 'SuperSecureLocalPassword123!@#'
# Convert to SecureString
[securestring]$secStringPassword = ConvertTo-SecureString $userPassword -AsPlainText -Force
[pscredential]$InitialCredObject = New-Object System.Management.Automation.PSCredential ($userName, $secStringPassword)

#VM's domain admin after creating DumpsterFire.local:
[string]$userName = "DumpsterFire\Administrator"
[string]$userPassword = 'SuperSecureLocalPassword123!@#'
# Convert to SecureString
[securestring]$secStringPassword = ConvertTo-SecureString $userPassword -AsPlainText -Force
[pscredential]$DFInitialCredObject = New-Object System.Management.Automation.PSCredential ($userName, $secStringPassword)

Set-Location "C:\VM_Stuff_Share\Training_Environment"


# --- Setup DF-DC1 ---
Invoke-Command -VMName "DF-DC1" -FilePath '.\VMConfig (DFDC1 P1).ps1' -Credential $InitialCredObject   #Configs IPv4, disables IPv6, renames the VM
Start-Sleep -Seconds 120
Invoke-Command -VMName "DF-DC1" -FilePath '.\VMConfig (DFDC1 P2).ps1' -Credential $InitialCredObject   #Makes the VM a DC in a new forest; DumpsterFire.local
Start-Sleep -Seconds 300
#'Guest Service Interface' must be enabled for Copy-VMFile to work
Enable-VMIntegrationService "Guest Service Interface" -VMName "DF-DC1"
Start-Sleep -Seconds 30
Copy-VMFile "DF-DC1" -SourcePath ".\Users.csv" -DestinationPath "C:\Users.csv" -CreateFullPath -FileSource Host
Start-Sleep -Seconds 30  
Invoke-Command -VMName "DF-DC1" -FilePath '.\VMConfig (DFDC1 P3).ps1' -Credential $DFInitialCredObject   #Creates Backup Ent Admin, users, computers, etc
Start-Sleep -Seconds 60
Invoke-Command -VMName "DF-DC1" {Install-Module PSWindowsUpdate -Force ; Get-WindowsUpdate -Install -Confirm:$false -AutoReboot} -Credential $DFInitialCredObject

#Last step; set the Administrator password

#shop.local Ent Admin:
[string]$userName = "DumpsterFire\Break.Glass"
[string]$userPassword = 'HolyShitThisIsADumpsterFire!'
# Convert to SecureString
[securestring]$secStringPassword = ConvertTo-SecureString $userPassword -AsPlainText -Force
[pscredential]$ThirdDomainAdminCredObject = New-Object System.Management.Automation.PSCredential ($userName, $secStringPassword)

Invoke-Command -VMName "DF-DC1" {Set-ADAccountPassword -Identity "Administrator" -Reset -NewPassword (ConvertTo-SecureString -AsPlainText 'HolyShitThisIsADumpsterFire!' -Force)} -Credential $ThirdDomainAdminCredObject


# --- Setup DF-DC2 ---

. .\Config-NIC.ps1
Config-NIC -VMName "DF-DC2" -IP "161"
Start-Sleep -Seconds 30
. .\Name-VM.ps1
Name-VM -VMName "DF-DC2" -NewName "DF-DC2"
Start-Sleep -Seconds 120
Invoke-Command -VMName "DF-DC2" -FilePath '.\VMConfig (JoinDomain).ps1' -Credential $InitialCredObject #Joins the domain
Start-Sleep -Seconds 120
Invoke-Command -VMName "DF-DC2" -FilePath '.\VMConfig (DFDC2 P2).ps1' -Credential $ThirdDomainAdminCredObject #Makes the VM a DC
Start-Sleep -Seconds 300
Invoke-Command -VMName "DF-DC2" -Credential $ThirdDomainAdminCredObject -ScripBlock {
Set-DnsServerForwarder -IPAddress "8.8.8.8", "8.8.4.4" -PassThru
Install-Module PSWindowsUpdate -Force 
Get-WindowsUpdate -Install -Confirm:$false -AutoReboot
}


# --- Seupt DF-Share --
. .\Config-NIC.ps1
Config-NIC -VMName "DF-Share" -IP "162"
Start-Sleep -Seconds 30
. .\Name-VM.ps1
Name-VM -VMName "DF-Share" -NewName "DF-Share"
Start-Sleep -Seconds 120
Invoke-Command -VMName "DF-Share" -FilePath '.\VMConfig (JoinDomain).ps1' -Credential $InitialCredObject #Joins the domain
Start-Sleep -Seconds 120
Invoke-Command -VMName "DF-Share" -FilePath '.\VMConfig (DF-Share).ps1' -Credential $ThirdDomainAdminCredObject #Creates share drive
#Upload filler data to the share
Enable-VMIntegrationService "Guest Service Interface" -VMName "DF-Share"
Start-Sleep -Seconds 30
Copy-VMFile "DF-Share" -SourcePath .\ShareDriveFiles.zip -DestinationPath "C:\Share\ManageAD\ShareDriveFiles.zip" -CreateFullPath -FileSource Host
Copy-vMFile "DF-Share" -SourcePath .\Mission_Critical_Data.txt -DestinationPath "C:\Share\Data\Mission_Critical_Data.txt" -CreateFullPath -FileSource Host
Start-Sleep -Seconds 30
Invoke-Command -VMName "DF-Share" {Expand-Archive -LiteralPath "C:\Share\ManageAD\ShareDriveFiles.zip" -DestinationPath "C:\Share\ManageAD"} -Credential $ThirdDomainAdminCredObject #Unzip the PS1s
Invoke-Command -VMName "DF-Share" {Remove-Item "C:\Share\ManageAD\ShareDriveFiles.zip" -Force} -Credential $ThirdDomainAdminCredObject #Remove the Zip file


# --- Seupt DF-Portal --

. .\Config-NIC.ps1
Config-NIC -VMName "DF-Portal" -IP "163"
Start-Sleep -Seconds 30
. .\Name-VM.ps1
Name-VM -VMName "DF-Portal" -NewName "DF-Portal"
Start-Sleep -Seconds 120
Invoke-Command -VMName "DF-Portal" -FilePath '.\VMConfig (JoinDomain).ps1' -Credential $InitialCredObject #Joins the domain
Start-Sleep -Seconds 120

#Get the IIS code from shop.local
#Create the website
Enable-VMIntegrationService "Guest Service Interface" -VMName "DF-Portal"
Start-Sleep -Seconds 30
Copy-VMFile "DF-Portal" -SourcePath ".\meettheteam.zip" -DestinationPath "C:\meettheteam.zip" -CreateFullPath -FileSource Host
Invoke-Command -VMName "DF-Portal" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
Install-WindowsFeature -name Web-Server -IncludeManagementTools 
New-NetFirewallRule -DisplayName "IIS" -LocalPort "80" -Action Allow -Profile Any -Protocol TCP -Direction Inbound
Start-Sleep -Seconds 30
Expand-Archive -Path "C:\meettheteam.zip" -DestinationPath "C:\inetpub\wwwroot\"
Start-Sleep -Seconds 30
Import-Module WebAdministration
Add-WebConfigurationProperty -pspath 'MACHINE/WEBROOT/APPHOST' -filter "system.webServer/defaultDocument/files" -name "." -value @{value='meettheteam.html'}
Set-WebConfigurationProperty -pspath 'MACHINE/WEBROOT/APPHOST' -filter "system.webServer/defaultDocument/files" -name "." -value @{value="meettheteam.html"; position="0"}
iisreset /restart
}
#Invoke-Command -VMName "Shop-Client" {icacls "C:\inetpub\wwwroot" /grant "IIS_IUSRS:(OI)(CI)R" /T} -Credential $ThirdDomainAdminCredObject


# --- Seupt DF-Client --
. .\Config-NIC.ps1
Config-NIC -VMName "DF-Client" -IP "169"
Start-Sleep -Seconds 30
. .\Name-VM.ps1
Name-VM -VMName "DF-Client" -NewName "DF-Client"
Start-Sleep -Seconds 120
Invoke-Command -VMName "DF-Client" -FilePath '.\VMConfig (JoinDomain).ps1' -Credential $InitialCredObject #Joins the domain
Start-Sleep -Seconds 120
Invoke-Command -VMName "DF-Client" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
Add-LocalGroupMember -Group "Remote Desktop Users" -Member "DumpsterFire\CommandGroup" 

$EdgePolicyPath = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"
New-Item -Path $EdgePolicyPath -Force | Out-Null

# Set the homepage URL and enable the Home button
Set-ItemProperty -Path $EdgePolicyPath -Name "HomepageLocation" -Value "http://DF-Portal" -Type String
Set-ItemProperty -Path $EdgePolicyPath -Name "HomepageIsNewTabPage" -Value 0 -Type DWord
Set-ItemProperty -Path $EdgePolicyPath -Name "ShowHomeButton" -Value 1 -Type DWord

# Force Edge to open the Homepage URL on startup instead of the New Tab page
Set-ItemProperty -Path $EdgePolicyPath -Name "RestoreOnStartup" -Value 4 -Type DWord
$StartupUrlsPath = "$EdgePolicyPath\RestoreOnStartupURLs"
New-Item -Path $StartupUrlsPath -Force | Out-Null
Set-ItemProperty -Path $StartupUrlsPath -Name "1" -Value "http://DF-Portal" -Type String
Install-Module PSWindowsUpdate -Force
Get-WindowsUpdate -Install -Confirm:$false -AutoReboot
}

#LAPS DC side
Invoke-Command -VMName "DF-DC1" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
$ADRoot = (Get-ADDomain).DistinguishedName
New-ADOrganizationalUnit -Name "Clients" -Path "$ADRoot"
Move-ADObject -Identity "cn=DF-Client,ou=Placeholder,$ADRoot" -TargetPath "ou=clients,$ADRoot"
Import-Module LAPS
Update-LapsADSchema -Confirm:$false
Start-Sleep -Seconds 60
Set-LapsADComputerSelfPermission -Identity "ou=clients,$ADRoot"
}

#LAPS client side
Invoke-Command -VMName "DF-Client" -Credential $ThirdDomainAdminCredObject -ScriptBlock {
$LapsPolicyPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\LAPS"
New-Item -Path $LapsPolicyPath -Force | Out-Null
# 1 = Backup password to Active Directory (1 = Entra ID)
Set-ItemProperty -Path $LapsPolicyPath -Name "BackupDirectory" -Value 2 -Type DWord
# Password complexity (4 = Large letters + small letters + numbers + specials)
Set-ItemProperty -Path $LapsPolicyPath -Name "PasswordComplexity" -Value 4 -Type DWord
# Password length (14-64 characters) and age in days
Set-ItemProperty -Path $LapsPolicyPath -Name "PasswordLength" -Value 16 -Type DWord
Set-ItemProperty -Path $LapsPolicyPath -Name "PasswordAgeDays" -Value 30 -Type DWord
# Optional: Encrypt the password in AD (requires 2016+ Domain Functional Level)
Set-ItemProperty -Path $LapsPolicyPath -Name "ADPasswordEncryptionEnabled" -Value 1 -Type DWord
# Trigger an immediate LAPS evaluation & password rotation
Invoke-LapsPolicyProcessing
}

#Verify LAPS
Invoke-Command -VMName "DF-DC1" {Get-LapsADPassword -Identity "DF-Client" -AsPlainText} -Credential $ThirdDomainAdminCredObject

#Check the logs for LAPS errors
Invoke-Command -VMName "DF-Client" {Get-WinEvent -LogName "Microsoft-Windows-LAPS/Operational" -MaxEvents 10 | Select-Object TimeCreated, Id, Message | Format-List} -Credential $ThirdDomainAdminCredObject