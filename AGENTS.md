# Instructions for local LLMs and coding agents

## Scope and defaults

This is a new Azure student security lab. Create only explicitly requested resources. The current Terraform root is `networking/`; compute is not implemented. Keep networking and shared security controls here. Future compute should use a separate `compute/` root with separate state and explicit network outputs as inputs. Do not invent existing infrastructure, credentials, remote URLs, account IDs, or state backends.

- Region: `northcentralus`.
- Network: `172.16.0.0/16`; external `172.16.0.0/24`, Linux `172.16.10.0/24`, Windows `172.16.20.0/24`; leave other address space unallocated.
- Linux bastion and Linux servers: **`Standard_B2als_v2`**, AMD x86-64, 2 vCPU, 4 GiB RAM, **32 GiB** OS disk.
- Windows Server and Windows jump host: **`Standard_B2as_v2`**, AMD x86-64, 2 vCPU, 8 GiB RAM, **128 GiB** OS disk.
- Storage: **`StandardSSD_LRS`**. No extra data disks by default. Use 64 GiB Linux only when the exercise justifies it.
- Keep Azure subnets private; no NAT Gateway, public IP or implicit outbound fallback. Bastion rules reference `172.16.0.10`. Subnet NSGs provide baseline filtering.
- Security rules permit outbound traffic, but private hosts have no general internet path. Do not claim security-group/NSG egress alone provides internet connectivity. Management into Linux/Windows is only from the bastion on TCP 22/3389 respectively. Do not open management to `0.0.0.0/0`.
- Default admin CIDRs are empty. Ask for real trusted CIDRs or leave disabled; never treat documentation example IPs as real inputs.
- Check regional SKU availability and quota before applying compute. Explain a necessary substitution and cost; do not silently change agreed defaults.

## Cost policy

Minimize recurring costs. Do not add managed NAT, public IPs, managed bastion/VPN, paid endpoints, paid logging/security services, extra disks, or always-on compute by default. Preserve the agreed AMD VM and disk recommendations; deploy only the hosts needed for an exercise, and stop/deallocate them between sessions. Explain and cost any connectivity addition before implementation. No general private-host internet access is promised by this baseline.

## Workflow and documentation

Read `README.md` and `docs/architecture.md` before changes. Maintain beginner-friendly Windows PowerShell and Linux Bash instructions separately, including expected results, downloads, account prerequisites and cleanup. Label prices as estimates with date, region, currency, runtime and exclusions. Keep this file, README, architecture and pricing consistent.

Run `terraform -chdir=networking fmt -check`, `init -backend=false`, `validate`, and `test` after Terraform changes. Review the diff and secret exclusions before committing. Commit `.terraform.lock.hcl`, but never credentials, `.terraform/`, `.tfvars`, state, binary plans, private keys or cloud CLI caches. Avoid applying or destroying resources unless the user requests cloud execution. Tests and documentation examples must not create billable resources automatically.

The authorized Git remote is `git@github.com:Cloud-lab-2026/Azure-Homelab.git`. Use this destination; do not publish elsewhere. Maintainer Git identity is Chris Krieger <ckriege2@emich.edu>. Do not use extra agents unless requested. Keep a validation record that separates local checks from live deployment evidence.
