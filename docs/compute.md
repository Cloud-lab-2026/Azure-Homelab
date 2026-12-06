# Independent compute stacks

[Documentation index](README.md) · [Required 14-vCPU quota and request steps](prerequisites.md#4-request-azure-b-series-vcpu-quota-before-deploying-compute) · [Network architecture](architecture.md) · [Pricing](pricing.md)

## What each stack creates

| Terraform root | Machines | Network | Default size / OS disk |
|---|---|---|---|
| `networking/` | No VMs | 172.16.0.0/16; three subnets | No NAT or allocated public IP |
| `compute/windows-servers/` | One Server 2019, one Server 2022, one Server 2025; graphical desktop images | internal-windows | B2as_v2 / 128 GiB Standard SSD each |
| `compute/rocky-linux/` | rocky01, rocky02, rocky03; Rocky Linux 9 | internal-linux | B2als_v2 / 32 GiB Standard SSD each |
| `compute/jump-host/` | One Windows 11 Enterprise | external | B2as_v2 / 128 GiB Standard SSD |

The network is a prerequisite, but no compute root depends on another compute root. Each has its own state and lock file. Destroying Rocky does not destroy Windows or the jump host. Build in any order after networking; practical access is easier with the jump host first. There are **seven VMs per cloud** when all defaults are applied.

Each compute root reads `../../networking/terraform.tfstate` through `terraform_remote_state`. Run commands from this repository root with `-chdir` as shown. For a relocated state file, set the root's `network_state_path` to its absolute path. For a remote backend, explicitly adapt the data source rather than pretending a local state copy is current. Read access to a state file exposes its full contents; secure all states. Account/region/tags come from networking, so this build does not silently choose another account.

## Network and access behavior

- Jump host private IPv4: `172.16.0.10`.
- Windows Server addresses: `172.16.20.19`, `.22`, `.25` for 2019/2022/2025.
- Rocky addresses: `172.16.10.11`, `.12`, `.13`.
- Jump host to Linux: TCP 22. Jump host to Windows: TCP 3389. Use **private IPv4** for these connections.
- Inbound jump-host RDP is restricted to networking's `admin_cidrs` (IPv4) and `admin_ipv6_cidrs` (IPv6). At least one trusted range is required for a public jump host. Neither `0.0.0.0/0` nor `::/0` is accepted. SSH server access into the jump host is not opened; it uses an SSH client.
- Only external is dual-stack. Internal hosts have no attached public IPs and no IPv6 assignment. Their subnets explicitly opt into Azure default outbound access.
- Azure gives the jump NIC a private IPv6 from `fd00:172:16::/64` and maps it to a Standard public IPv6 resource. The VNet also has `fd00:172:16::/48`.
- The jump host's IPv4/IPv6 must not be treated as stable addresses across a release/recreate. Connecting over IPv6 also requires an IPv6-capable administrator connection and a matching trusted IPv6 prefix.

The jump-host compute stack provides public IPv4 and IPv6. No NAT Gateway is provisioned. A Windows desktop license is distinct from VM capacity: verify your Azure Windows 11 licensing or dev/test eligibility, then set `windows_client_license_confirmed = true`. The default false intentionally blocks deployment until you do so.

## 1. Prepare tools and credentials

Complete the [Windows setup](windows-setup.md) or [Linux setup](linux-setup.md). VM deployment needs compute permissions in addition to networking. Use the intended subscription and register Microsoft.Compute if necessary: `az provider register --namespace Microsoft.Compute --wait`. Each compute stack creates its own resource group; Contributor scope must cover it.

The optional cross-platform lifecycle helper needs **Python 3.9+**: [Windows installer](https://www.python.org/downloads/windows/) or Ubuntu `sudo apt-get install python3`. Verify `python --version` on Windows or `python3 --version` on Linux. Windows setup should add Python to PATH. These scripts call the same cloud CLI and Terraform used in setup; no extra Python packages are required.

For public-key input, create an **RSA** key with `ssh-keygen -t rsa -b 3072 -f PATH_TO_NEW_KEY`. Choose a new filename and protect the private key; never overwrite an existing key. AWS Windows uses RSA to encrypt its generated Administrator password. Use separate keys for Windows password recovery and Rocky administration if desired. A key name in AWS is not the private key.

To SSH *from the jump host*, generate the Rocky SSH key **on the jump host** and supply only its `.pub` contents to the Rocky stack before building it. For example, in jump-host PowerShell:

```powershell
New-Item -ItemType Directory -Force "$HOME\.ssh" | Out-Null
ssh-keygen -t rsa -b 3072 -f "$HOME\.ssh\lab-rocky"
Get-Content "$HOME\.ssh\lab-rocky.pub"
```

Copy only that public text to the Terraform workstation. Do not paste private keys into Terraform, user data, source control or RDP clipboard. The jump host's private key stays there. Independent creation of Rocky remains supported if you supply a suitable public key in advance. Changing an AWS key-pair definition does not reliably rotate an existing guest's authorized keys; rotate inside the guest or intentionally rebuild.

## 2. Apply the network update

Configure trusted ranges in `networking/terraform.tfvars`, then:

```text
terraform -chdir=networking init
terraform -chdir=networking plan -out=network.tfplan
terraform -chdir=networking show network.tfplan
terraform -chdir=networking apply network.tfplan
```

The saved plan executes without another confirmation. The update adds external IPv6 addressing/routing and trusted IPv6 RDP rules. It does not create the jump host or allocate its public IPs. Review changes carefully if an older network already exists. Never delete networking state to work around an update error.

## 3. Verify images before building

Defaults use current image discovery (`latest` in Azure, newest official matching AMI in AWS). Regional availability and subscription permissions have **not** been verified by a live deployment. Pin image versions/AMI IDs after discovery for repeatable classes; image changes can replace machines and erase OS disks.

Run these read-only Azure discovery commands:

```text
az vm image list --location northcentralus --publisher MicrosoftWindowsServer --offer WindowsServer --sku 2019-datacenter-gensecond --all --output table
az vm image list --location northcentralus --publisher MicrosoftWindowsServer --offer WindowsServer --sku 2022-datacenter-azure-edition --all --output table
az vm image list --location northcentralus --publisher MicrosoftWindowsServer --offer WindowsServer --sku 2025-datacenter-azure-edition --all --output table
az vm image list --location northcentralus --publisher resf --offer rockylinux-x86_64 --sku 9-base --all --output table
az vm image list --location northcentralus --publisher MicrosoftWindowsDesktop --offer windows-11 --sku win11-24h2-ent --all --output table
az vm list-skus --location northcentralus --resource-type virtualMachines --size Standard_B2 --all --output table
```

Confirm x64 architecture, image generation/security features and size availability for your subscription. Windows 11 uses Secure Boot and vTPM. The documented defaults must not be replaced silently if unavailable. Rocky uses the RESF Community Edition (no paid support subscription) and its Marketplace purchase-plan metadata. Inspect its terms and software price before accepting:

```text
az vm image terms show --urn resf:rockylinux-x86_64:9-base:latest
az vm image terms accept --urn resf:rockylinux-x86_64:9-base:latest
```

The second command accepts legal terms; run it only after reviewing them. Acceptance is subscription-wide and is not owned by any compute stack. See [Rocky on Azure](https://learn.microsoft.com/en-us/azure/virtual-machines/workloads/rocky-linux/rocky-linux-options) and [Windows 11 eligibility](https://learn.microsoft.com/en-us/azure/virtual-machines/windows/windows-desktop-multitenant-hosting-deployment).

Set `image_versions` for the Windows server root (keys `2019`, `2022`, `2025`) and `image_version` for Rocky/jump. The jump's `image_sku` is configurable if a supported newer Windows 11 Enterprise image is deliberately selected.

## 4. Set stack inputs

From the repository root, copy each desired stack's `terraform.tfvars.example` to `terraform.tfvars` inside that stack. Examples contain no passwords or keys. Copy only on first setup; preserve existing files afterward.

PowerShell examples:

```powershell
Copy-Item compute/windows-servers/terraform.tfvars.example compute/windows-servers/terraform.tfvars
Copy-Item compute/rocky-linux/terraform.tfvars.example compute/rocky-linux/terraform.tfvars
Copy-Item compute/jump-host/terraform.tfvars.example compute/jump-host/terraform.tfvars
$env:TF_VAR_ssh_public_key = (Get-Content "$HOME\.ssh\lab-key.pub" -Raw).Trim()
```

Bash equivalents:

```bash
cp compute/windows-servers/terraform.tfvars.example compute/windows-servers/terraform.tfvars
cp compute/rocky-linux/terraform.tfvars.example compute/rocky-linux/terraform.tfvars
cp compute/jump-host/terraform.tfvars.example compute/jump-host/terraform.tfvars
export TF_VAR_ssh_public_key="$(cat "$HOME/.ssh/lab-key.pub")"
```

Substitute your actual public-key path. For Rocky, use the public key whose private half will be used on the jump host. Terraform ignores an environment variable if that root has no matching declared variable. The files and environment values are local; `git check-ignore` should confirm variable files are excluded.

For Windows stacks supply the password without putting it into command history:

```powershell
$LabPassword = Read-Host "Windows administrator password" -AsSecureString
$env:TF_VAR_admin_password = [System.Net.NetworkCredential]::new('', $LabPassword).Password
```

```bash
read -r -s -p 'Windows administrator password: ' TF_VAR_admin_password
printf '\n'
export TF_VAR_admin_password
```

Use a strong Azure-compatible password. The default username is `labadmin`. These values are marked sensitive in Terraform, but **the password is still in local state and saved plans**. Protect those files. Keep the same password available for later plans, including IP-release operations. After a session use `Remove-Item Env:TF_VAR_admin_password` in PowerShell or `unset TF_VAR_admin_password` in Bash. For jump, verify licensing then edit `windows_client_license_confirmed = true`; no license purchase is performed automatically.

## 5. Build each group separately

Run any desired block, after networking. Review each plan before its apply; applying a saved plan executes immediately.

**Windows Server group:**

```text
terraform -chdir=compute/windows-servers init
terraform -chdir=compute/windows-servers plan -out=build.tfplan
terraform -chdir=compute/windows-servers show build.tfplan
terraform -chdir=compute/windows-servers apply build.tfplan
terraform -chdir=compute/windows-servers output
```

**Rocky group:**

```text
terraform -chdir=compute/rocky-linux init
terraform -chdir=compute/rocky-linux plan -out=build.tfplan
terraform -chdir=compute/rocky-linux show build.tfplan
terraform -chdir=compute/rocky-linux apply build.tfplan
terraform -chdir=compute/rocky-linux output
```

**External jump host:**

```text
terraform -chdir=compute/jump-host init
terraform -chdir=compute/jump-host plan -out=build.tfplan
terraform -chdir=compute/jump-host show build.tfplan
terraform -chdir=compute/jump-host apply build.tfplan
terraform -chdir=compute/jump-host output
```

Each block affects only that root's state/resources. `enabled_servers` can select a subset in the internal roots, for example `enabled_servers = ["2019"]` or `["rocky01", "rocky03"]`. Removing a key from an existing deployment **destroys that VM and its OS disk**, so inspect the plan. Do not use `-target` as a normal lifecycle shortcut.

## 6. Connect and verify

Use the jump's current public IPv4 for RDP (`mstsc /v:ADDRESS` on Windows), or bracket the IPv6 literal (`mstsc /v:[IPv6_ADDRESS]`). Your public source must match the trusted networking input; default empty CIDR lists intentionally block public jump deployment.

Sign in as `labadmin` using the password you supplied. Windows 11 normally includes OpenSSH Client; verify `Get-Command ssh`. If absent, run `Add-WindowsCapability -Online -Name OpenSSH.Client~~~~0.0.1.0` in elevated PowerShell. Marketplace Windows images are expected to enable RDP through Azure provisioning; verify the RDP service and Windows Firewall if a TCP check succeeds but login fails.

From the jump host:

```powershell
Test-NetConnection 172.16.10.11 -Port 22
Test-NetConnection 172.16.20.19 -Port 3389
ssh labadmin@172.16.10.11
mstsc /v:172.16.20.19
```

Repeat for all six internal addresses. Use the SSH key generated on the jump; the AWS Rocky default account is `rocky`, Azure uses `labadmin`. Confirm each OS version (`Get-ComputerInfo` or `cat /etc/rocky-release`). Test that a non-jump host cannot initiate internal SSH/RDP. Test HTTPS from the two internal networks to validate Azure platform default outbound access. Existing VMs may need stop/deallocate/start after a subnet outbound flag change.

## 7. Stop, start and inspect without destroying disks

From the repository root, use `python` on Windows and `python3` on Linux. These commands operate only on the IDs recorded in the selected state:

```text
python scripts/lab.py stop windows-servers
python scripts/lab.py stop rocky-linux
python scripts/lab.py stop jump-host
python scripts/lab.py start windows-servers
python scripts/lab.py start rocky-linux
python scripts/lab.py start jump-host
python scripts/lab.py status jump-host
```

Optional single-host example: `python scripts/lab.py stop windows-servers --host 2019`, or `python scripts/lab.py start rocky-linux --host rocky02`. Replace `python` with `python3` on Linux. Stop/start do not intentionally destroy VMs or OS disks. The helper verifies the AWS account and explicitly scopes Azure commands to the state subscription. Normal `stop` deallocates Azure compute but retains public IPs.

### Azure stop and release both public IPs

```text
python scripts/lab.py stop-release jump-host
```

This deallocates the VM, writes `public_access_enabled = false` to ignored `compute/jump-host/zz-power.auto.tfvars.json`, plans NIC detachment and deletion of both public IPs, and requires you to type **APPLY** after reviewing the plan. It refuses changes to VMs, disks or other resources during the IP-only step. If the plan fails or you decline, the VM is stopped but IP charges may continue until removal succeeds. The persistent input file keeps a subsequent ordinary apply from recreating them accidentally.

To restore access:

```text
python scripts/lab.py start jump-host
```

The helper sets the same runtime input true, presents an IP/NIC-only plan for approval, applies it, then starts the VM. Both public addresses may change. The ignored runtime input persists across destroy/rebuild; remove it or set it true before a new build if you want public access restored immediately. Check `terraform -chdir=compute/jump-host output public_addresses` after completion. Supply the Windows password input again when the helper plans. If unrelated drift/configuration changes appear, resolve them through the ordinary reviewed build workflow first.

This is a manual lifecycle command, **not** a guest-shutdown event handler. Shutting down Windows from its Start menu does not delete Azure IP resources, and can leave compute allocated. Use the helper to deallocate and release. Standard static addresses are released only when their resources are deleted. See [Azure public IP behavior](https://learn.microsoft.com/en-us/azure/virtual-network/ip-services/virtual-network-public-ip-address).

Retained disks continue to cost money when VMs are stopped. Destroying a VM deletes its Terraform-managed OS disk in this configuration; back up any lab work first. Closing RDP/SSH does not stop a VM.

## 8. Destroy one group

**Windows Server group only:**

```text
terraform -chdir=compute/windows-servers plan -destroy -out=destroy.tfplan
terraform -chdir=compute/windows-servers show destroy.tfplan
terraform -chdir=compute/windows-servers apply destroy.tfplan
```

**Rocky group only:**

```text
terraform -chdir=compute/rocky-linux plan -destroy -out=destroy.tfplan
terraform -chdir=compute/rocky-linux show destroy.tfplan
terraform -chdir=compute/rocky-linux apply destroy.tfplan
```

**Jump host only:**

```text
terraform -chdir=compute/jump-host plan -destroy -out=destroy.tfplan
terraform -chdir=compute/jump-host show destroy.tfplan
terraform -chdir=compute/jump-host apply destroy.tfplan
```

All three leave networking and the other compute stacks intact. Destroy **all compute roots first** before destroying `networking/`. A jump-host rebuild also destroys its local SSH private key unless you backed it up securely; plan how Rocky access will be restored. Never delete state as a cleanup method.
