# First complete Azure lab build

[Documentation index](README.md) · [Prerequisites](prerequisites.md) · [Compute commands](compute.md) · [Remote access](remote-access.md)

Use this checklist in order for a **new seven-VM lab**. It connects the detailed guides into one workflow. Run workstation commands on your own computer; run commands marked **jump host** inside its remote desktop. Do not run Terraform on the jump host. Stop at the first error and keep your state files.

## Before you begin

- Obtain a sandbox subscription/account and permissions for both networking and compute from [prerequisites](prerequisites.md). You need a payment/credit arrangement; the complete lab is not free.
- Confirm **14 available vCPUs** in the specified region, not just permission to create an empty network. Follow the quota request instructions in prerequisites. The optional extra Linux bastion needs 2 more vCPUs, but is not part of this first build.
- Use Windows 11 x64 with PowerShell or Ubuntu 24.04 x86-64 with Bash. Complete the matching [Windows](windows-setup.md) or [Linux](linux-setup.md) instructions for Git, Terraform, cloud CLI, SSH, RDP client, Python, authentication and cloning.
- Ensure your workstation/network permits outbound HTTPS for downloads/cloud APIs and TCP 3389 to the jump host. If a school firewall blocks RDP, ask the instructor for an approved access method; opening cloud ports to everyone will not fix it.
- Review [pricing](pricing.md) and budget alerts. Be ready to stop/deallocate all VMs after class; retained disks and allocated public IPv4 still incur charges.
- If you already have resources/state, this is not a reset procedure. Follow [operations](operations.md) instead. An AWS lab using the old `172.16` range needs a reviewed rebuild before adopting `172.17`.

## Build networking

Follow your OS setup guide through **step 9**. Use a unique lab name and the intended account. Leave optional Linux bastion and site-to-site options false for the first build.

For a usable jump host, set `admin_cidrs` in `networking/terraform.tfvars` to your **real public IPv4 plus `/32`**, rather than leaving it empty. Obtain that address from your instructor/network administrator or an approved public-IP service while on the same connection you will use for RDP. A `192.168.x.x`/`10.x.x.x` laptop address and the example `203.0.113.10` are not your public source. Your public address may change when you connect a VPN or switch networks. IPv6 administrator CIDRs are optional; the first login can use IPv4 even though the jump host has both public address families.

If you already applied the network with empty administrator CIDRs, edit them, then review and apply a new networking plan using [compute step 2](compute.md#2-build-or-verify-the-network). Expected result: network plus three subnets; **no VMs yet**.

Return from `networking/` to the repository root with `cd ..`. All remaining Terraform commands on this page use `-chdir` and run from that root. `git rev-parse --show-toplevel` prints the expected root path. Do not destroy networking at the end of the OS guide; continue below.

## Prepare compute inputs

1. Complete [image and size checks](compute.md#3-verify-images-before-building). Confirm all required images exist in your account/region and their minimum OS disk fits the configured capacity. Resolve licensing/Marketplace approval and quota before applying. An empty image result is a blocker, not permission to substitute a paid image or another architecture.
2. Copy the three `terraform.tfvars.example` files using [compute step 4](compute.md#4-set-stack-inputs). Copy only once. Edit the resulting local files with Notepad on Windows or Nano on Linux. A commented `# ssh_public_key` line must be uncommented to set a value.
3. Keep networking and each compute root's state in its own folder. Do not copy the repository/state into a second deployment workspace. Protect the entire checkout with your OS account permissions and keep backups outside Git.

### Azure password and Windows 11 eligibility

Verify eligible Windows 11 licensing/dev-test rights using [compute preparation](compute.md#3-verify-images-before-building), then set `windows_client_license_confirmed = true` in `compute/jump-host/terraform.tfvars`. Do not set it merely to bypass the check. Keep `public_access_enabled = true` for initial access. Accept the Rocky image terms in the selected subscription after reviewing them.

Use [compute step 4](compute.md#4-set-stack-inputs) to securely set `TF_VAR_admin_password` in your current shell. The example uses `labadmin` for all Azure Windows VMs. Keep the password in your password manager and re-supply it for later plans and IP-release commands. The password is sensitive but still exists in protected state/plans. The Azure Windows stacks do not need an SSH key; the Rocky key is created after the jump host is reachable.

## Build the Windows jump host first

On the workstation, from the repository root:

```text
terraform -chdir=compute/jump-host init
terraform -chdir=compute/jump-host validate
terraform -chdir=compute/jump-host plan -out=build.tfplan
terraform -chdir=compute/jump-host show build.tfplan
terraform -chdir=compute/jump-host apply build.tfplan
terraform -chdir=compute/jump-host output
```

Run each command separately; review the saved plan before apply, which executes without another confirmation. Expect one Windows jump host at **172.16.0.10** with public IPv4/IPv6. Its resource group is created automatically.

Follow [Windows jump-host login](remote-access.md#connect-through-the-windows-jump-host). Use labadmin and the password you supplied. Use the **public IPv4** shown by the output, not `172.16.0.10`, from your workstation. Expect a Windows desktop. Resolve this login before deploying Rocky so you can generate its key in the correct place.

## Generate the Rocky key on the jump host

Inside the Windows jump host's desktop, open PowerShell and follow [SSH key creation](remote-access.md#ssh-keys). Verify `Get-Command ssh, ssh-keygen` first; the remote-access guide explains installing OpenSSH Client if absent. Generate the key once, use a passphrase, and retain its private half on the jump host.

Copy only the displayed `.pub` text back to your workstation (RDP clipboard may need enabling in the client). Edit `compute/rocky-linux/terraform.tfvars` and add:

```hcl
ssh_public_key = "ssh-rsa REPLACE_WITH_THE_JUMP_HOST_PUBLIC_KEY_LINE"
```

The public key may safely be copied; never transfer the private key via clipboard or Terraform. Do not run the workstation recovery-key command inside the jump host. A later jump-host rebuild needs secure key recovery or deliberate internal authorized-key rotation.

## Build the internal groups

Back on the **workstation**, run the Windows Server group block and then the Rocky group block from [compute step 5](compute.md#5-build-each-group-separately). Initialize each root and review each saved plan before apply. Defaults create all three hosts in each group. Expected outputs:

| Group | Private addresses | First-login identity |
|---|---|---|
| Windows 2019 / 2022 / 2025 | `172.16.20.19`, `172.16.20.22`, `172.16.20.25` | `labadmin`, supplied password |
| Rocky 01 / 02 / 03 | `172.16.10.11`, `172.16.10.12`, `172.16.10.13` | `labadmin`, jump-host SSH key |

A new RDP session to an internal Windows server uses that server's credentials. Keep the password input consistent for later plans on each Windows root. Internal VMs have no public addresses; access them through the jump host using [remote-access instructions](remote-access.md).

## Confirm the complete lab

- Confirm seven VMs in the intended account/region and the three expected subnets. Azure uses four resource groups; AWS uses one VPC with separate compute state files.
- From the Windows jump host, SSH into **all three Rocky hosts**, then RDP into **each Windows Server**. Confirm OS versions with `cat /etc/rocky-release` and `Get-ComputerInfo` respectively.
- Check that ordinary internal hosts cannot initiate unapproved lateral SSH/RDP and that internal hosts have no public IPs. A failed ping is not sufficient evidence either way.
- Test HTTPS outbound from both internal subnets as documented in remote access.
- Run a normal `terraform plan` in each applied root with its original inputs. Investigate unexpected changes, especially replacement caused by newly discovered images. Pin verified image versions/AMI IDs for repeatable classes.

## End class or remove the lab

For a break, use the [stop/start helper](compute.md#7-stop-start-and-inspect-without-destroying-disks) on **all three compute groups**. Closing RDP or the terminal does not stop billing. Use the separate stop-release operation if you also want Azure jump public IPs deleted. Disks persist and remain billable.

For full removal, use [compute destroy](compute.md#8-destroy-one-group) for the Windows Servers, Rocky and jump host, then [network cleanup](operations.md#cleanup). Review each deletion plan. Verify resources in the console before treating cleanup as complete; preserve state until resources are gone. Optional Linux VPN hosts, if separately provisioned later, need their own cleanup and must be removed from network dependencies first.

The default lab needs no WireGuard or Tailscale setup. Those are optional extensions in [remote access](remote-access.md), not missing steps in the seven-VM deployment.
