# --- 1. Windows Domain Controller (VPC Identity) ---
resource "google_compute_instance" "dc_vm" {
  name         = "dc-server"
  machine_type = "e2-standard-2"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "windows-cloud/windows-server-2022-dc-v20260415"
      size  = 50
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet_identity.id
    network_ip = "10.0.1.3"
  }

    metadata = {
    windows-startup-script-ps1 = <<EOF

$admin = [adsi]"WinNT://./Administrator,user"
$admin.SetPassword("Abdel@2026_Secure")

$regPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System"
if (!(Test-Path $regPath)) { New-Item $regPath -Force }
New-ItemProperty -Path $regPath -Name "LocalAccountTokenFilterPolicy" -Value 1 -PropertyType DWORD -Force


winrm quickconfig -quiet
winrm set winrm/config/service/auth '@{Basic="true"}'
winrm set winrm/config/service '@{AllowUnencrypted="true"}'


netsh advfirewall firewall add rule name="WinRM-HTTP" dir=in action=allow protocol=TCP localport=5985
EOF
  }
}

# --- 2. Windows Client (VPC Clients) ---
resource "google_compute_instance" "win_client_vm" {
  name         = "win-client"
  machine_type = "e2-standard-2"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "windows-cloud/windows-server-2022-dc-v20240313"
      size  = 50
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet_clients.id
    network_ip = "10.0.2.4"
  }

  metadata = {
    sysprep-specialize-script-ps1 = <<EOF
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$url = "https://raw.githubusercontent.com/ansible/ansible/devel/examples/scripts/ConfigureRemotingForAnsible.ps1"
$file = "$env:temp\ConfigureRemotingForAnsible.ps1"
# Retry loop for download (in case NAT is still initializing)
for($i=0; $i -lt 5; $i++) {
    try { (New-Object System.Net.WebClient).DownloadFile($url, $file); break; }
    catch { Start-Sleep -Seconds 15 }
}
powershell.exe -ExecutionPolicy ByPass -File $file
netsh advfirewall firewall add rule name="WinRM-HTTP" dir=in action=allow protocol=TCP localport=5985
$admin = [adsi]"WinNT://./admin,user"
$admin.SetPassword("Abdel@2026_Secure")
EOF
  }
}

# --- 3. RHEL Client (VPC Clients) ---
resource "google_compute_instance" "rhel_vm" {
  name         = "rhel-cli"
  machine_type = "e2-medium"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "rhel-cloud/rhel-9"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet_clients.id
    network_ip = "10.0.2.3"
  }

  metadata = {
    ssh-keys = "ansible:${file("~/.ssh/id_rsa.pub")}"
  }
}

# --- 4. Ubuntu Client (VPC Clients) ---
resource "google_compute_instance" "ubuntu_vm" {
  name         = "ubuntu-cli"
  machine_type = "e2-medium"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet_clients.id
    network_ip = "10.0.2.2"
  }

  metadata = {
    ssh-keys = "ansible:${file("~/.ssh/id_rsa.pub")}"
  }
}

# --- 5. Bastion Host / Ansible Controller (VPC Identity) ---
resource "google_compute_instance" "bastion" {
  name         = "bastion-host"
  machine_type = "e2-medium"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet_identity.id
    network_ip = "10.0.1.2"
    access_config {
      # Ephemeral public IP for SSH access
    }
  }

  metadata_startup_script = <<EOF
#!/bin/bash
apt-get update
apt-get install -y ansible python3-pip
pip3 install pywinrm
mkdir -p /home/ansible/.ssh
echo "${file("~/.ssh/id_rsa")}" > /home/ansible/.ssh/id_rsa
chmod 400 /home/ansible/.ssh/id_rsa
chown -R ansible:ansible /home/ansible/.ssh
EOF

  metadata = {
    ssh-keys = "ansible:${file("~/.ssh/id_rsa.pub")}"
  }
}
