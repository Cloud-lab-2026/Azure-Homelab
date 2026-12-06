# Prerequisites and account preparation

[Documentation index](README.md) · [Windows](windows-setup.md) · [Linux](linux-setup.md)

## 1. Prepare a workstation

Use a supported Windows 11 x64 workstation with PowerShell, or Ubuntu 24.04 LTS x86-64 with Bash and `sudo`. ARM64 workstations need ARM64 tool downloads even though the cloud VMs are AMD x86-64. Reserve several GiB of local disk for provider plugins and tools. A browser, internet access, a text editor, and permission to install software are required. No local hypervisor or Docker is needed.

The full Linux command sequence targets Ubuntu. Other distributions must use their matching vendor installation instructions; do not paste `apt` commands into Fedora, Rocky or Arch. WSL users follow Linux instructions entirely inside WSL, with separate CLI credentials and working directory.

## 2. Download sources

| Tool | Required version / purpose | Official source |
|---|---|---|
| Git | Current supported release; downloads code and tracks changes | [Git downloads](https://git-scm.com/downloads) |
| Terraform CLI | `>= 1.9.0, < 2.0.0`; installs providers and manages infrastructure | [HashiCorp install/downloads](https://developer.hashicorp.com/terraform/install) |
| Azure CLI | Current supported release; authenticates to your cloud account | [Microsoft install guide](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) |
| OpenSSH client | `ssh` and `ssh-keygen` for Linux administration and keys | Installed in the OS setup walkthrough |
| RDP client | Windows Remote Desktop or Linux Remmina | Installed in the OS setup walkthrough |
| Python | 3.9+ for stop/start/status helper | [Python downloads](https://www.python.org/downloads/) |
| Text editor | Notepad or any editor that saves plain UTF-8 text | [Optional VS Code](https://code.visualstudio.com/download) |

Use official downloads; avoid third-party repackaged installers. Terraform downloads its provider during `init`; no separate provider installer is needed.

## 3. Obtain a cloud account and permissions

For a school-managed lab, obtain a dedicated subscription or explicit sandbox access from your instructor. For a personal lab, create an account at [Azure free account](https://azure.microsoft.com/en-us/free/) or check eligibility for [Azure for Students](https://azure.microsoft.com/en-us/free/students/). Complete identity/billing enrollment and enable MFA. Credits and eligibility are account-specific; this repository does not assume the lab is free.

In [Azure Portal](https://portal.azure.com/), open **Subscriptions**, select the lab subscription, and record its subscription ID and tenant. Subscription-level **Contributor** access is a practical starting role for this new-resource-group lab; an instructor may grant a narrower custom role. You need resource-group creation, Network resource management, and provider registration rights. This does not require Owner or role-assignment permissions.

Terraform creates `rg-<lab_name>` for networking and a separate `rg-<lab_name>-<stack>` for each compute stack you apply. You do not need to create a resource group in the portal first. See the [resource-group inventory](architecture.md#resource-groups-created-automatically).

An existing resource-group-only grant is insufficient because Terraform creates a new group. Ask the instructor to adjust the sandbox scope rather than broadening access to production. AzureRM may register required resource providers during setup. The setup guides explicitly register `Microsoft.Network`.

Set a budget alert under **Cost Management → Budgets** for the lab subscription before applying. Budget alerts notify; they do not automatically stop spending. Check that your student subscription permits the network resources in North Central US. The networking root needs no NAT Gateway or public IP; the jump-host compute root provisions public IPv4 and IPv6.

## 4. Request Azure B-series vCPU quota before deploying compute

**Recommended capacity for one complete lab: 14 standard (not Spot) vCPUs in North Central US.** All seven machines use 2 vCPUs each:

| Systems | Count | Size | Required vCPUs |
|---|---:|---|---:|
| Windows Server 2019, 2022 and 2025 | 3 | `Standard_B2as_v2` | 6 |
| Windows 11 jump host | 1 | `Standard_B2as_v2` | 2 |
| Rocky Linux 9 | 3 | `Standard_B2als_v2` | 6 |
| **Total** | **7** | | **14** |

Azure checks both the VM-family quota and **Total Regional vCPUs**. An empty networking deployment consumes no VM vCPU quota. Obtain adequate quota before applying any compute stack; request an increase if the available quota is insufficient. Do not request the older B-series family merely because its name starts with B.

### Check sizes, quota families and available quota

After installing Azure CLI and signing in using the Windows or Linux walkthrough, run these commands in PowerShell or Bash. Replace the subscription placeholder first:

```text
az account set --subscription "YOUR-SUBSCRIPTION-ID"
az provider register --namespace Microsoft.Compute --wait
az vm list-skus --location northcentralus --resource-type virtualMachines --all --query "[?name=='Standard_B2as_v2' || name=='Standard_B2als_v2'].{Size:name,QuotaFamily:family,Restrictions:restrictions}" --output json
az vm list-usage --location northcentralus --query "[].{Quota:name.localizedValue,FamilyKey:name.value,Used:currentValue,Limit:limit}" --output table
```

The SKU output must contain both exact sizes. Match each `QuotaFamily` key to the usage output's `FamilyKey`; this avoids guessing portal family labels. Allocate **8 vCPUs** for B2as_v2 workloads and **6 vCPUs** for B2als_v2 workloads. If both SKU records return the same family, request **14 in that one family**; if they return different families, request **8 and 6 respectively**. The regional requirement remains **14**. A missing SKU or a subscription restriction needs instructor/Azure support review; quota approval alone does not guarantee SKU availability.

For a new, otherwise empty subscription, these numbers are the requested **total limits**, not increments. If another workload uses the subscription, add its usage to the corresponding family and regional requirements. Keep a higher existing limit; do not request a reduction.

### Submit the request in Azure Portal

1. Sign in to [Azure Portal](https://portal.azure.com/) with the lab subscription's Contributor role or equivalent quota-request permissions.
2. Search for **Quotas**, open it, and select **Compute**.
3. On **My quotas**, filter to the lab subscription and **North Central US**. Find the standard VM-family quota rows matched above.
4. Select the relevant row(s), choose **New Quota Request → Enter a new limit** (or the request-increase pencil), and enter the total family limits calculated above.
5. Submit the request. If unavailable or rejected, use its support-request link and provide the region, exact VM sizes, counts and desired limits. Do not silently substitute a region or SKU.
6. Wait for approval, then check **Total Regional vCPUs**. Azure may raise it with the family request; if it is still below 14 available vCPUs, request the required regional limit too.
7. Rerun `az vm list-usage` and confirm `Limit - Used` covers each family's lab requirement and the regional 14-vCPU requirement before the first compute apply.

Microsoft limits quota-increase requests to paid subscriptions. If a student/free offer blocks the request, ask the instructor for an eligible lab subscription; any billing upgrade requires the account owner's decision. A quota request does not deploy VMs or reserve capacity.

References: [VM quota rules](https://learn.microsoft.com/en-us/azure/virtual-machines/quotas), [family quota request procedure](https://learn.microsoft.com/en-us/azure/quotas/per-vm-quota-requests), [regional quota requests](https://learn.microsoft.com/en-us/azure/quotas/regional-quota-requests), and [request permissions and subscription eligibility](https://learn.microsoft.com/en-us/azure/quotas/quickstart-increase-quota-portal). Checked December 6, 2026; no request has been submitted for your subscription.

## 5. Obtain these values

| Value | Where it comes from |
|---|---|
| Repository clone URL | `https://github.com/Cloud-lab-2026/Azure-Homelab.git` (HTTPS); see the README for the SSH alternative |
| Cloud account ID | Subscription UUID from Azure Portal / `az account show` |
| `owner` | Your student/team identifier |
| `lab_name` | Unique label, 3–24 lowercase letters/digits/hyphens, starting with a letter |
| `admin_cidrs` | Your trusted public IPv4 address with `/32`; empty is acceptable for network-only deployment |

Your private laptop address (for example `192.168.1.20`) is not your public administrator IP. Ask your instructor or network administrator for the correct egress IP, especially when using a VPN. `203.0.113.10/32` in examples is documentation-only. Management CIDRs must be `/24` or narrower; prefer `/32`.

## 6. Understand the boundaries

Azure uses `172.16.0.0/16` and AWS uses `172.17.0.0/16`. The optional [WireGuard add-on](remote-access.md#optional-wireguard-site-to-site-azure--aws) connects them. Use separate state and unique names per student; repeated copies still need nonoverlapping ranges if interconnected.

Only perform security exercises against systems you own or have permission to test. The initial configuration creates empty subnets, with no vulnerable services or remote logins deployed.

## Compute prerequisites

The original network role does not automatically cover VM deployment. See [compute preparation](compute.md) for compute permissions, Windows licensing, image availability/Marketplace terms, SSH keys, administrator CIDRs for both IP families, and Python for lifecycle commands. These are verified before deployment, not assumed from schema validation.

Optional Linux bastion and cross-cloud management rules are disabled by default. See [remote access](remote-access.md) for the complete rule matrix and configuration; these options provision no Linux VM.

## GitHub access before cloning

Public repositories can be cloned without signing into GitHub. If the instructor keeps this repository private, first create/sign into your own GitHub account, accept the repository/organization invitation and confirm you can open the repository in your browser. Git credentials are separate from Azure/AWS credentials.

On Windows, Git Credential Manager normally opens browser authentication. On Linux with no credential helper, HTTPS Git can prompt for a username and password: enter your GitHub username and a repository-authorized personal access token **as the password**, not your GitHub account password. Create a fine-grained token through GitHub **Settings → Developer settings → Personal access tokens → Fine-grained tokens**, select the authorized resource owner and this repository, and request read access to repository contents for cloning; the organization may require approval. Use the school's approved method if tokens are restricted. Never put tokens in a clone URL, command history, Terraform or a plaintext credential store. See [GitHub authentication documentation](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/about-authentication-to-github).
