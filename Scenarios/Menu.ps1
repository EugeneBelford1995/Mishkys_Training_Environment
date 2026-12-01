$CurrentPath = (Get-Location).Path
Set-Location .\Scenarios
. .\Scenarios.ps1

# --- Show the menu ---
function Show-Menu {
    param (
        [string]$Title = "Pick a scenario to troubleshoot"
    )
    Clear-Host
    Write-Host "================ $Title ================"
    
    Write-Host "1. 2LT Dike might have gotten lost and tripped on a cord."
    Write-Host "2. CPT Sobel might have gotten a little overzealous with the FW."
    Write-Host "3. 2LT Dike was seen wandering around in C:\Windows\System32\drivers\etc\hosts looking a bit lost."
    Write-Host "4. 2LT Dike might have gotten confused while running ncpa.cpl and drank the wrong CIDR."
    Write-Host "5. CPT Sobel wandered into the DNS Server settings again."
    Write-Host "6. CPT Sobel got lost in the server room and may have tripped on a cord."
    Write-Host "7. CPT Sobel was seen mucking about with the computer accounts."
    Write-Host "8. 2LT Dike said something about setting an IP and then he left."
    Write-Host "9. CPT Sobel might have gotten a bit overzealous with the CDR's account."
    Write-Host "10. CPT Sobel said trust me bro, I'm fixing the CDR's account."
    Write-Host "11. 2LT Dike said something about locking down the sensitive data ... "
    Write-Host "12. 2LT Dike hit a button and then said he had to go to Bn and left ... "
    Write-Host "13. CPT Sobel got lost in services.msc on DF-Portal."
    Write-Host "14. CPT Sobel might have held the compass wrong, DNS wise."
    Write-Host "15. 2LT Dike said he was fixing the CDR's DTG."
    Write-Host "Q. Press 'Q' to quit."
}

# --- Get the user's menu choice & run the proper function ---
Do
 {
    Show-Menu
    $selection = Read-Host "Please make a selection"
    switch ($selection)
    {
    '1'
    {
        "Good morning, the CDR can't connect to anything from DF-Client"
        Disconnect-NIC
    } 
    
    '2' 
    {
        "The CDR can't connect to anything from DF-Client, saw a message about the FW"
        MisConfig-FW
    }
    
    '3'
    {
        "The CDR is on DF-Client and says he can't hit the portal"
        MisConfig-Hosts
    }

    '4'
    {
        "The CDR can't connect to anything from DF-Client. The local admin account can't either."
        MisConfig-Subnet
    }

    '5'
    {
        "Multiple users are saying that they can't hit DF-Portal."
        MisConfig-DNSRecord
    }

    '6'
    {
        "Helpdesk is reporting weird errors when they try to create new user accounts."
        Config-MemberServerP2
    }
    
    '7'
    {
        "No one can login to DF-Client, something about a trust issue?"
        Cause-TrustIssue
    }
    
    '8'
    {
        "Users are reporting odd connection issues and something about a conflict."
        Cause-IPConflict
    }
    
    '9'
    {
        "The CDR said the system is both telling him to change his password and not letting him."
        Screwup-Account
    }

    '10'
    {
        "The CDR said he can't login at all on any system."
        Screwup-Account2
    }

    '11'
    {
        "The CDR can't hit the share and we can't even find the files. It's weird."
        FUBAR-Share
    }

    '12' 
    {
        "The CDR can't hit the share but it looks fine to us."
        Remove-CDR
    }

    '13'
    {
        "The CDR can't hit the Portal. We can't either."
        Stop-IIS
    }

    '14'
    {
        "The CDR can use Google but can't hit the share drive or the portal."
        Screwup-DNS
    }

    '15'
    {
        "The CDR can't login, something about being expired."
        Expire-Account
    }
    
    'q'
    {
    }
    default
    {
        Write-Warning "Invalid selection '$selection'. Enter 1-15 or Q to quit."
    }

    }
    if ($selection -ne 'q') {pause}
 }
 Until ($selection -eq 'q')

 Write-Host "We hope you enjoyed Mishka's Training Range for new helpdesk/junior admins."
 Write-Host "Please leave any suggestions in the comments of the Medium writeup on Mishka's tool."
 Set-Location $CurrentPath