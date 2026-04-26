# 🏛️ Active Directory Domain Deployment in GCP using Terraform & Ansible

> Fully automated deployment of a Windows Active Directory domain on Google Cloud Platform, provisioned with **Terraform** (HCL) and configured with **Ansible** + **PowerShell**.

---

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Project Structure](#project-structure)
- [Configuration](#configuration)
- [Deployment](#deployment)
- [Teardown](#teardown)
- [Technologies Used](#technologies-used)
- [Contributing](#contributing)

---

## Overview

This project automates the end-to-end deployment of a Windows Server Active Directory (AD) domain controller on Google Cloud Platform. It eliminates manual infrastructure provisioning by combining:

- **Terraform** — to provision GCP resources (VPC, subnets, firewall rules, Compute Engine Windows VMs).
- **Ansible** — to orchestrate the post-provisioning configuration steps.
- **PowerShell** — to install and configure the AD Domain Services (ADDS) role and promote the server to a domain controller.

The result is a repeatable, version-controlled, and infrastructure-as-code-driven AD environment that can be spun up or torn down in minutes.

---

## Architecture

```
┌─────────────────────────────────────────────────────┐
│                  Google Cloud Platform               │
│                                                     │
│  ┌──────────────────────────────────────────────┐   │
│  │               VPC Network                   │   │
│  │                                              │   │
│  │  ┌────────────────────────────────────────┐  │   │
│  │  │              Subnet                    │  │   │
│  │  │                                        │  │   │
│  │  │   ┌──────────────────────────────┐     │  │   │
│  │  │   │  Windows Server VM           │     │  │   │
│  │  │   │  (Domain Controller)         │     │  │   │
│  │  │   │                              │     │  │   │
│  │  │   │  • AD DS Role                │     │  │   │
│  │  │   │  • DNS Server                │     │  │   │
│  │  │   │  • SYSVOL / NETLOGON         │     │  │   │
│  │  │   └──────────────────────────────┘     │  │   │
│  │  └────────────────────────────────────────┘  │   │
│  │                                              │   │
│  │  Firewall Rules:                             │   │
│  │  • RDP (3389) — Admin access                 │   │
│  │  • WinRM (5985/5986) — Ansible               │   │
│  │  • DNS (53) — Domain resolution              │   │
│  └──────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────┘

Local Machine
  ├── Terraform  →  Provisions GCP infrastructure
  └── Ansible    →  Configures AD via WinRM + PowerShell
```

---

## Prerequisites

Before you begin, make sure you have the following installed and configured:

| Tool | Version | Purpose |
|------|---------|---------|
| [Terraform](https://developer.hashicorp.com/terraform/downloads) | >= 1.3 | Infrastructure provisioning |
| [Ansible](https://docs.ansible.com/ansible/latest/installation_guide/) | >= 2.12 | Configuration management |
| [Google Cloud SDK](https://cloud.google.com/sdk/docs/install) | Latest | GCP authentication & CLI |
| [Python](https://www.python.org/downloads/) | >= 3.8 | Required by Ansible |
| `pywinrm` Python package | Latest | Ansible WinRM connectivity |

You also need:

- An active **GCP account** with billing enabled.
- A GCP **project** already created.
- A **Service Account** with the `Editor` or `Compute Admin` + `Network Admin` roles, and its JSON key downloaded.
- The `gcloud` CLI authenticated: `gcloud auth application-default login`

Install the required Python package for WinRM:

```bash
pip install pywinrm
```

---

## Project Structure

```
.
├── gcp-project/
│   ├── main.tf              # Core GCP resources (VPC, subnet, VM, firewall)
│   ├── variables.tf         # Input variable declarations
│   ├── terraform.tfvars     # Variable values (not committed — add yours)
│   ├── outputs.tf           # Output values (e.g., VM public IP)
│   ├── inventory.ini        # Ansible inventory (auto-populated or manual)
│   ├── playbook.yml         # Ansible playbook — AD configuration
│   └── scripts/
│       └── setup_ad.ps1     # PowerShell script to install & configure ADDS
└── README.md
```

---

## Configuration

### 1. GCP Credentials

Place your service account JSON key in the project directory and reference it in `terraform.tfvars`:

```hcl
# terraform.tfvars
project_id       = "your-gcp-project-id"
region           = "us-central1"
zone             = "us-central1-a"
credentials_file = "./service-account-key.json"
```

### 2. Active Directory Settings

Customize the AD domain parameters inside the Ansible playbook (`playbook.yml`) or the PowerShell script (`setup_ad.ps1`):

```powershell
# Example variables inside setup_ad.ps1
$DomainName    = "corp.example.com"
$DomainNetBIOS = "CORP"
$SafeModeAdminPassword = ConvertTo-SecureString "YourSafeModePwd!" -AsPlainText -Force
```

### 3. Ansible Inventory

After Terraform applies, update `inventory.ini` with the VM's external IP (or use an output variable to populate it automatically):

```ini
[domain_controllers]
<VM_EXTERNAL_IP> ansible_user=Administrator ansible_password=<VM_PASSWORD> ansible_connection=winrm ansible_winrm_transport=ntlm ansible_winrm_server_cert_validation=ignore
```

---

## Deployment

### Step 1 — Initialize Terraform

```bash
cd gcp-project/
terraform init
```

### Step 2 — Preview the Plan

```bash
terraform plan
```

Review the resources Terraform will create before applying.

### Step 3 — Provision GCP Infrastructure

```bash
terraform apply
```

Type `yes` when prompted. Terraform will create:
- A VPC network and subnet
- A Windows Server Compute Engine instance
- Firewall rules for RDP, WinRM, and DNS

> **Note:** Note the output `vm_external_ip` and update your Ansible inventory.

### Step 4 — Run the Ansible Playbook

```bash
ansible-playbook -i inventory.ini playbook.yml
```

Ansible will connect to the Windows VM over WinRM and execute the PowerShell script to:
1. Install the `AD-Domain-Services` Windows feature
2. Install the `DNS` server role
3. Promote the server to a domain controller
4. Restart the VM to complete domain promotion

### Step 5 — Verify

After the VM reboots (~5 minutes), RDP into it using the external IP:

```
mstsc /v:<VM_EXTERNAL_IP>
```

Log in and verify:

```powershell
Get-ADDomain
Get-ADForest
```

---

## Teardown

To destroy all provisioned GCP resources:

```bash
terraform destroy
```

Type `yes` when prompted. This will permanently delete all VMs, network resources, and firewall rules created by this project.

---

## Technologies Used

| Technology | Role |
|------------|------|
| **Terraform (HCL)** | Infrastructure as Code — provisions all GCP resources |
| **Ansible** | Configuration orchestration — runs playbooks over WinRM |
| **PowerShell** | Windows Server — installs and configures Active Directory |
| **Google Cloud Platform** | Cloud provider — hosts all compute and network resources |
| **Windows Server** | Operating system for the domain controller VM |

---

## Contributing

Contributions, issues, and feature requests are welcome!

1. Fork the repository
2. Create your feature branch: `git checkout -b feature/my-feature`
3. Commit your changes: `git commit -m 'Add my feature'`
4. Push to the branch: `git push origin feature/my-feature`
5. Open a Pull Request

---

## Author

**Abdelrhman Mohamed**
- GitHub: [@abdelrhmanmohamed1234](https://github.com/abdelrhmanmohamed1234)

---

> ⚠️ **Security Note:** Never commit your `service-account-key.json`, `terraform.tfvars`, or any file containing credentials to version control. Add them to your `.gitignore`.
