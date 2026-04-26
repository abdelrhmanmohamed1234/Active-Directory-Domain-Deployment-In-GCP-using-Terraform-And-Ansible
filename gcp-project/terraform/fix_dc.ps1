# 1. Force the password for Administrator
$admin = [adsi]"WinNT://./Administrator,user"
$admin.SetPassword("Abdel@2026_Secure")

# 2. Disable UAC restrictions for WinRM
$registryPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System"
$name = "LocalAccountTokenFilterPolicy"
if (!(Test-Path $registryPath)) { New-Item -Path $registryPath -Force }
New-ItemProperty -Path $registryPath -Name $name -Value 1 -PropertyType DWORD -Force

# 3. Setup WinRM for Ansible
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$url = "https://raw.githubusercontent.com/ansible/ansible/devel/examples/scripts/ConfigureRemotingForAnsible.ps1"
$file = "$env:temp\ConfigureRemotingForAnsible.ps1"
(New-Object System.Net.WebClient).DownloadFile($url, $file)
powershell.exe -ExecutionPolicy ByPass -File $file
