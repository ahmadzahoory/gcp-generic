#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

$Username = "gcpadmin"
$Password = ConvertTo-SecureString 'Lab-password@123' -AsPlainText -Force

# Create user or update password
if (Get-LocalUser -Name $Username -ErrorAction SilentlyContinue) {
    Set-LocalUser -Name $Username -Password $Password
}
else {
    New-LocalUser -Name $Username -Password $Password
}

Enable-LocalUser -Name $Username

# Add user to Administrators
$AdminGroup = Get-LocalGroup -SID 'S-1-5-32-544'
$User = Get-LocalUser -Name $Username

if (-not (Get-LocalGroupMember -Group $AdminGroup.Name |
    Where-Object { $_.SID.Value -eq $User.SID.Value })) {
    Add-LocalGroupMember -Group $AdminGroup.Name -Member $User
}

# Set hostname
if ($env:COMPUTERNAME -ne "desk") {
    Rename-Computer -NewName "desk" -Force
}
