#Create a share drive. Give Domain Admins FullControl.

New-Item "C:\Share" -ItemType Directory
New-Item "C:\Share\ManageAD" -ItemType Directory
New-Item "C:\Share\Data" -ItemType Directory
New-SMBShare -Name "Share" -Path "C:\Share"
#New-SMBShare -Name "Data" -Path "C:\Share\Data"

Set-Location C:
$ACL = Get-Acl -Path "C:\Share\ManageAD"
#Disable inheritance 
$ACL.SetAccessRuleProtection($true,$false)
#Allow FullControl for us\Administrators
$AccessRule2 = New-Object System.Security.AccessControl.FileSystemAccessRule("builtin\Administrators","FullControl","ContainerInherit,ObjectInherit","None","Allow")
#Remove us\Users read rights
$AccessRule3 = New-Object System.Security.AccessControl.FileSystemAccessRule("builtin\Users","Read","Allow")

#Apply the above
$ACL.SetAccessRule($AccessRule2)
$ACL.RemoveAccessRule($AccessRule3)
$ACL | Set-Acl -Path "C:\Share\ManageAD"
#Confirm
#(Get-Acl -Path "C:\Lab Share\Sensitive").Access | Format-Table IdentityReference,FileSystemRights,AccessControlType,IsInherited,InheritanceFlags -AutoSize

Set-Location C:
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
#Confirm
#(Get-Acl -Path "C:\Lab Share\Sensitive").Access | Format-Table IdentityReference,FileSystemRights,AccessControlType,IsInherited,InheritanceFlags -AutoSize