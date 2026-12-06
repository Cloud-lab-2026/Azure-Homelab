# Azure security home lab with Terraform

A new, reproducible cloud lab for college security students in **North Central US (`northcentralus`)**. This repository creates its own network from scratch. It does not require an existing VNet/VPC, subnet, gateway, VM, or Terraform state backend.

**Current build: network plus three independent compute stacks.** Optional compute creates three Windows Servers (2019/2022/2025), three Rocky Linux 9 servers, and one external Windows 11 Enterprise jump host. Internal hosts have private IPv4 only; the jump has public IPv4 and IPv6. No NAT Gateway is provisioned. Public addresses belong to the jump-host compute stack.

**[Build / destroy / stop / start instructions](docs/compute.md)** include separate commands for each group and public-IP release behavior.

## Start here

**New student? Follow the [first complete build checklist](docs/first-build.md).** It ties account setup, tools, quota, networking, keys, all seven VMs and cleanup into one ordered path.

1. Read [prerequisites and cloud account setup](docs/prerequisites.md).
2. Follow the complete [Windows/PowerShell walkthrough](docs/windows-setup.md) or [Linux/Bash walkthrough](docs/linux-setup.md).
3. Review the [network architecture and access rules](docs/architecture.md).
4. Follow [independent compute deployment and lifecycle](docs/compute.md).
5. Use the [operations, verification, and cleanup guide](docs/operations.md).

**[Full documentation index](docs/README.md)** · [Price estimates](docs/pricing.md) · [Troubleshooting](docs/troubleshooting.md) · [Local LLM instructions](AGENTS.md)

## Resource groups created automatically

Terraform creates the required resource groups; **do not create them manually before deployment**. A new Azure subscription/sandbox with the permissions in [prerequisites](docs/prerequisites.md) is sufficient. The default `lab_name` is `security-lab`.

| Terraform root | Resource group with the default lab name | Contents |
|---|---|---|
| `networking/` | `rg-security-lab` | VNet, subnets, NSGs and optional routing resources |
| `compute/windows-servers/` | `rg-security-lab-windows-servers` | Three Windows Server VMs and their NICs/disks |
| `compute/rocky-linux/` | `rg-security-lab-rocky-linux` | Three Rocky Linux VMs and their NICs/disks |
| `compute/jump-host/` | `rg-security-lab-jump-host` | Windows 11 jump host, NIC, disk and public IPs |

Names follow `rg-<lab_name>` for networking and `rg-<lab_name>-<stack>` for compute. All use the network's region, `northcentralus` by default. Applying only networking creates only its resource group; each compute group's resource group is created when that stack is applied. Terraform orders resource-group creation before its dependent resources automatically.

Build networking first, then the required compute stacks. Each stack owns its resource group in its own state. Destroy compute stacks before networking; do not put unrelated resources into these lab groups or manually delete the groups as a shortcut. The optional Linux VPN bastion is not provisioned by these roots and has no automatically created resource group here.

## Network plan

| Network / subnet | Address range | Purpose |
|---|---|---|
| VNet | `172.16.0.0/16` | One student's or team's independent lab |
| `external` | `172.16.0.0/24` | Windows jump host |
| `internal-linux` | `172.16.10.0/24` | Three Rocky Linux hosts |
| `internal-windows` | `172.16.20.0/24` | Server 2019 / 2022 / 2025 |
| Remaining space | Unallocated within the `/16` | Reserved for later exercises |

Internal Linux and Windows subnets opt into Azure platform default outbound access, with outbound traffic permitted by NSGs. Only the jump host can initiate SSH (TCP 22) into Linux and RDP (TCP 3389) into Windows. Trusted administrator public CIDRs control entry to the bastion; the default empty list opens no inbound administration. Other internal inbound traffic is blocked until an exercise explicitly adds it.

The internal subnets are nonprivate in Azure’s outbound-access terminology, while their VMs retain private NIC addresses. External keeps default outbound access disabled. Jump-host rules reference `172.16.0.10`; the jump-host stack adds public IPv4/IPv6 for trusted RDP access. Managed Azure Bastion is not used.

**Cost priority:** no managed NAT or managed bastion. Public addresses are allocated only by the requested jump-host stack. The empty-network baseline is estimated at **$0/month** for the resources it provisions, before usage or account-specific services. Use only the VMs needed for an exercise and stop/deallocate them afterward. Jump-host public IPv4 and internet transfer can be billable; public IPv6 addresses are free. See the [network cost verification](docs/pricing.md#network-cost-verification--december-6-2026).

Default outbound uses Microsoft-managed, changeable egress IPs and does not enable inbound access. There is no additional NAT/public-IP resource charge, but outbound bandwidth can be billed. See [connectivity details](docs/architecture.md).

## AMD VM defaults and estimated unit prices

Estimates checked **December 5, 2026**, USD, pay-as-you-go/On-Demand, **730 running hours/month**. Windows Server licensing is included; Linux assumes an image with no paid OS subscription. These are planning estimates, not a quote or free-tier promise.

| Role | Count | AMD size | OS disk each | Compute/hour each | Compute/month each |
|---|---:|---|---|---:|---:|
| Rocky Linux 9 | 3 | `Standard_B2als_v2` | 32 GiB Standard SSD | $0.0376 | $27.45 |
| Windows Server 2019/2022/2025 | 3 | `Standard_B2as_v2` | 128 GiB Standard SSD | $0.0844 | $61.61 |
| Windows 11 jump host | 1 | `Standard_B2as_v2` | 128 GiB Standard SSD | $0.0752 base compute | $54.90 base compute |

Seven-host compute estimate: **$322.08/month** at 730 hours each or **$44.12** at 100 hours each. Windows 11 assumes eligible license/dev-test rights with no extra Windows license included in this estimate. Disks, jump public IPs, traffic, snapshots and taxes are additional.

Use `StandardSSD_LRS` for the recommended OS disks. Disk size is an explicit lab choice; image defaults vary. Linux hosts collecting substantial logs or captures may need 64 GiB. B-series performance falls to baseline when CPU credits run out.

**For local LLMs and coding agents:** keep these AMD sizes and disk sizes as the compute defaults. Read [AGENTS.md](AGENTS.md) first. Do not silently substitute Intel/ARM, bigger machines, Premium storage, or paid security services. Document any necessary exception and its cost. See [pricing sources and assumptions](docs/pricing.md).

## Repository layout

```text
AGENTS.md                  Defaults and instructions for coding agents
README.md                  Start here
networking/                Independent Terraform root; run Terraform here
  versions.tf              Terraform/provider constraints
  providers.tf             Cloud authentication/account guard
  variables.tf             Inputs, subnet map and tags
  main.tf                  New resource group/VNet or VPC
  subnets.tf               Three empty subnets
  routing.tf               Minimal routing; no NAT or allocated public IP
  security.tf              NSGs/security groups and bastion management rules
  outputs.tf               IDs and context for compute stacks
  terraform.tfvars.example Safe starting values; copy to ignored terraform.tfvars
  .terraform.lock.hcl      Committed provider versions/checksums
  tests/                   Mocked routing and security checks
compute/windows-servers/   Three Windows Server VMs; independent state
compute/rocky-linux/       Three Rocky Linux 9 VMs; independent state
compute/jump-host/         Dual-stack public jump host; independent state
scripts/lab.py             Stop/start/status and Azure IP-release helper
docs/                      Setup, architecture, pricing and operation guides
```

Each clone has local Terraform state in `networking/` initially. Do not operate the same deployment from multiple independent clones. A shared state backend is a later, explicit setup step, documented in [operations](docs/operations.md).

## GitHub repository

[Cloud-lab-2026/Azure-Homelab](https://github.com/Cloud-lab-2026/Azure-Homelab)

The student walkthroughs use HTTPS: `https://github.com/Cloud-lab-2026/Azure-Homelab.git`. The maintainer SSH remote is `git@github.com:Cloud-lab-2026/Azure-Homelab.git`. Never include credentials in a clone URL.

## Validation status

See [validation record](docs/validation.md) for checks actually performed. Static Terraform validation does not verify subscription/account permissions, region capacity, or live connectivity. No cloud deployment is implied by this documentation.

[Remote access guide](docs/remote-access.md): Windows jump host, optional Linux WireGuard/Tailscale access, and optional Azure–AWS WireGuard routing.

New to AI-assisted coding? Follow the [student guide to local LLM code changes](docs/local-llm.md) for a small first exercise and a reviewed Terraform workflow.
