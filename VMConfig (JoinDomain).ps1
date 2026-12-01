#shop.local Ent Admin:
[string]$userName = "DumpsterFire\Break.Glass"
[string]$userPassword = 'HolyShitThisIsADumpsterFire!'
# Convert to SecureString
[securestring]$secStringPassword = ConvertTo-SecureString $userPassword -AsPlainText -Force
[pscredential]$credObject = New-Object System.Management.Automation.PSCredential ($userName, $secStringPassword)

If($env:USERDOMAIN -ne "DumpsterFire.local")
{
netsh advfirewall firewall set rule group="Network Discovery" new enable=Yes
Add-Computer -DomainName DumpsterFire.local -Credential $credObject -Restart -Force
}

Else{Write-Host "System is already on the domain." | Out-Null}