# Linux setup: clean workstation to Azure lab

[Documentation index](README.md) · [Prerequisites](prerequisites.md)

This page covers the **network stack**. For the seven VMs, independent compute states, stop/start and IP release, use [compute lifecycle](compute.md).

The complete command path below targets **Ubuntu 24.04 LTS x86-64 with Bash** and a user with `sudo`. First read the cloud account and billing [prerequisites](prerequisites.md). For another distribution, use the linked vendor installer for that distribution before resuming at authentication. No existing tool installation is assumed.

## 1. Identify the machine and install prerequisites

```bash
cat /etc/os-release
uname -m
sudo apt-get update
sudo apt-get install -y git curl unzip gnupg ca-certificates lsb-release less groff nano openssh-client python3 remmina remmina-plugin-rdp
git --version
ssh -V
python3 --version
```

Expect Ubuntu and `x86_64` for this exact path. `aarch64` requires ARM64 downloads. `apt-get update` refreshes the package index; the next command installs Git and download/signature tools. It does not upgrade the whole system. Stop if package installation fails.

## 2. Install Terraform from HashiCorp's signed repository

```bash
sudo install -m 0755 -d /usr/share/keyrings
lab_key_dir=$(mktemp -d)
curl -fsSL https://apt.releases.hashicorp.com/gpg -o "$lab_key_dir/hashicorp.asc"
gpg --show-keys --fingerprint "$lab_key_dir/hashicorp.asc"
```

Compare the signing-key fingerprint with [HashiCorp's official install instructions](https://developer.hashicorp.com/terraform/install) before continuing. Then:

```bash
gpg --dearmor < "$lab_key_dir/hashicorp.asc" | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null
printf 'deb [arch=%s signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com %s main\n' "$(dpkg --print-architecture)" "$(lsb_release -cs)" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt-get update
sudo apt-get install -y terraform
terraform version
command -v terraform
```

Expect Terraform **1.x, at least 1.9.0**. These commands register HashiCorp's repository with a scoped signing key and install its CLI. Do not change the Ubuntu codename to force an unsupported repository. Use the official binary download path if your distribution is unsupported.

For Fedora/Rocky/RHEL, use the matching RPM instructions on the same HashiCorp page and install Git with `dnf`. For Arch-based systems, consult your distribution's package documentation. Resume only after `git --version` and `terraform version` succeed.

## 3. Install the cloud CLI

Download Microsoft's Ubuntu/Debian installer into an isolated temporary directory, inspect it, and run it. This adds Microsoft's package repository and installs Azure CLI; it requires `sudo`.

```bash
lab_install_dir=$(mktemp -d)
curl -fsSL https://aka.ms/InstallAzureCLIDeb -o "$lab_install_dir/install-azure-cli.sh"
less "$lab_install_dir/install-azure-cli.sh"
sudo bash "$lab_install_dir/install-azure-cli.sh"
az version
```

Press `q` to exit `less`. Expect `az version` to print JSON containing `azure-cli`. Follow [Microsoft's Linux instructions](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli-linux) if your distribution is not supported by this script. Leave the temporary download for inspection or remove only the specific directory printed by `printf '%s\n' "$lab_install_dir"` when finished.

## 4. Authenticate and verify the destination

```bash
az login
az account list --output table
```

Complete browser sign-in and MFA. If no browser opens, use `az login --use-device-code` and follow the displayed Microsoft sign-in instructions. Replace the UUID below:

```bash
lab_subscription_id='REPLACE_WITH_SUBSCRIPTION_UUID'
az account set --subscription "$lab_subscription_id"
az account show --query '{Name:name,Subscription:id,Tenant:tenantId}' --output table
az provider register --namespace Microsoft.Network --wait
```

Confirm your subscription and tenant. Provider registration may take several minutes. Azure CLI saves login information under your user's `.azure` directory. Do not commit it. The subscription ID also goes into your local variable file.

## 5. Clone the repository

Use the HTTPS GitHub URL below. For a private repository, use the host's supported credential helper or SSH key setup; do not put tokens in command history, URLs or a plaintext Git credential store.

```bash
mkdir -p "$HOME/Source"
cd "$HOME/Source"
lab_repo_url='https://github.com/Cloud-lab-2026/Azure-Homelab.git'
git clone "$lab_repo_url" terraform-azure-security-lab
cd terraform-azure-security-lab
git status
git remote -v
git config user.name 'Your Name'
git config user.email 'you@example.edu'
```

Expect a clean working tree and the correct origin URL. Set your real Git identity; it labels commits and does not authenticate you.

## 6. Create the local variables

```bash
cd networking
umask 077
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars
```

On later runs, edit the existing file instead of overwriting it. Replace `subscription_id` with your subscription UUID. Set `owner`, choose a unique `lab_name`, and keep the documented region. Keep `admin_cidrs = []` or enter your actual trusted public IPv4 CIDR. In Nano use Ctrl+O, Enter to save, then Ctrl+X to exit.

## 7. Confirm the local file is ignored

```bash
git check-ignore terraform.tfvars
git status --short
```

Expect the filename from `check-ignore` and no tracked variable file. `umask 077` limits newly created files to your user. Never store cloud credentials in Terraform inputs or commit state.

## 8. Initialize and validate Terraform

Run these commands from the repository's `networking` directory:

```bash
terraform init
terraform fmt -check
terraform validate
```

- `init` downloads the provider selected by `.terraform.lock.hcl` and initializes the local backend. Expect **Terraform has been successfully initialized!** It does not create cloud resources.
- `fmt -check` checks formatting. A clean result has no filenames and exits successfully. Run `terraform fmt` only when you intentionally want to format edits.
- `validate` checks configuration structure. Expect **Success! The configuration is valid.** It does not prove cloud permissions or connectivity.

These commands run inside `networking/`. Later compute instructions run from the repository root with `terraform -chdir=...`; the root itself contains no Terraform configuration. Keep the committed lock file; do not delete it to work around a provider error.

## 9. Preview and deploy intentionally

```bash
terraform plan -out=lab.tfplan
terraform show lab.tfplan
```

Review every resource and the account/region. Expect the network, three subnets, routing and security controls; **no NAT Gateway, allocated public IP, VMs or disks**. A fresh build should not destroy unrelated resources. A plan is not a deployment. Binary plan files may contain sensitive values and are ignored by Git.

Only when ready to create the reviewed lab resources:

```bash
terraform apply lab.tfplan
terraform output
```

**Applying a saved plan executes immediately without another yes/no prompt.** Review before running it. Expect **Apply complete!** and network/security IDs. Save state securely in place; do not delete or commit it. Confirm the network in the cloud console using [operations](operations.md). You cannot test SSH/RDP or host egress yet because the networking root alone creates no hosts.

## 10. Continue to the seven VMs

The network is ready; do **not** destroy it if you want to build the VMs. Return to the repository root:

```text
cd ..
```

Continue with the [first complete build checklist](first-build.md), starting at **Prepare compute inputs**. Keep the same terminal so its cloud profile/subscription context remains available. The default empty administrator CIDRs block public jump-host deployment: set a real trusted source as directed in the checklist.

## 11. End the lab and return later

When the cloud network is no longer needed, destroy any compute stacks first using [compute cleanup](compute.md#8-destroy-one-group). Return to `networking/` before running the following network teardown commands:

```bash
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
```

Review that the plan targets only your lab. Then run `terraform apply destroy.tfplan` to execute the reviewed teardown. Closing your terminal does not remove resources. See [cleanup and state handling](operations.md).

To update code later, return to the repository root, run `git status`, and then `git pull --ff-only`. Preserve local changes and `networking` state. Run `terraform init` and review a fresh plan after pulling.

## Expected Azure resource group

The networking apply creates `rg-<lab_name>` automatically (default: `rg-security-lab`) before creating the VNet and NSGs. No manual resource-group creation command is needed. After applying, from the repository root, check its name:

```text
terraform -chdir=networking output -raw resource_group_name
```

Find that group under **Azure Portal → Resource groups** in the selected lab subscription. The [compute stacks](compute.md) each create a separate group when applied; see the [complete resource-group inventory](architecture.md#resource-groups-created-automatically).
