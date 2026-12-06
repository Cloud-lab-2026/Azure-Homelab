# Network architecture and compute

[Documentation index](README.md) · [Operations](operations.md)

## Design goal

One independent student/team lab, built from scratch in North Central US (`northcentralus`). The networking root creates networking only; [three compute roots](compute.md) separately create the seven VMs. It does not discover or adopt pre-existing networks. Applying networking alone leaves the subnets empty. Apply compute roots separately to populate them.

| Object | CIDR | Future role |
|---|---|---|
| VNet | `172.16.0.0/16` | Lab boundary |
| external | `172.16.0.0/24` | Bastion and explicitly approved public-facing hosts |
| internal-linux | `172.16.10.0/24` | Linux lab targets |
| internal-windows | `172.16.20.0/24` | Windows lab targets |

All other address ranges remain unallocated. The subnet names are labels; they do not install an OS or enforce which OS can be deployed.

## Resource groups created automatically

Terraform creates the required resource groups; **do not create them manually before deployment**. A new Azure subscription/sandbox with the permissions in [prerequisites](prerequisites.md) is sufficient. The default `lab_name` is `security-lab`.

| Terraform root | Resource group with the default lab name | Contents |
|---|---|---|
| `networking/` | `rg-security-lab` | VNet, subnets, NSGs and optional routing resources |
| `compute/windows-servers/` | `rg-security-lab-windows-servers` | Three Windows Server VMs and their NICs/disks |
| `compute/rocky-linux/` | `rg-security-lab-rocky-linux` | Three Rocky Linux VMs and their NICs/disks |
| `compute/jump-host/` | `rg-security-lab-jump-host` | Windows 11 jump host, NIC, disk and public IPs |

Names follow `rg-<lab_name>` for networking and `rg-<lab_name>-<stack>` for compute. All use the network's region, `northcentralus` by default. Applying only networking creates only its resource group; each compute group's resource group is created when that stack is applied. Terraform orders resource-group creation before its dependent resources automatically.

Build networking first, then the required compute stacks. Each stack owns its resource group in its own state. Destroy compute stacks before networking; do not put unrelated resources into these lab groups or manually delete the groups as a shortcut. The optional Linux VPN bastion is not provisioned by these roots and has no automatically created resource group here.

## Routing and access boundaries

The default deployment has no managed NAT or VPN gateway. Azure internal hosts use platform default outbound; AWS internal hosts have no general internet route. External public addresses are supplied by compute, not the network stack.

See [remote access](remote-access.md) for the traffic paths, complete access-rule matrix, credentials, Windows jump-host instructions and optional WireGuard/Tailscale configuration. The optional site link adds routes to the other cloud's nonoverlapping `/16`, preserves source IPs and admits only remote jump-host SSH/RDP. All VPN options default off.

## Which security controls belong here?

Subnet NSGs and the VNet belong in `networking/`. Application-specific rules can be added deliberately during a compute exercise. If NIC NSGs are added later, traffic must pass both the subnet and NIC controls; a NIC allow cannot override a subnet deny.

## Independent compute integration

Use the three independent `compute/` roots documented in [compute lifecycle](compute.md). Pass the output subnet/security IDs as explicit inputs or use an intentionally secured shared-state design. The current local state is not a multi-user state service.

- Linux bastion/server: `Standard_B2als_v2`, AMD x86-64, 2 vCPU, 4 GiB, 32 GiB OS disk.
- Windows Server/jump host: `Standard_B2as_v2`, AMD x86-64, 2 vCPU, 8 GiB, 128 GiB OS disk.
- Storage: `StandardSSD_LRS`.
- Use the exact bastion private IP `172.16.0.10`; allow internal management only from it.
- Select appropriate x86-64 images and verify regional availability/quota; VM recommendations are not deployment-capacity guarantees.

The implemented Windows jump host provides a remote desktop and SSH client. This VM-based design is different from the managed Azure Bastion service; that paid service and its dedicated subnet are not part of this build.

## State and isolation

Each repository is an independent Git repository and Terraform root. A new clone has no knowledge of existing resources until supplied with the correct state/backend. Never run an unconnected second clone against the same intended deployment: it may create duplicates. Terraform state contains ownership mappings and potentially sensitive values, even when no passwords are currently defined.

Azure uses `172.16.0.0/16`; AWS uses `172.17.0.0/16`. Connect them only through the optional [WireGuard site-to-site add-on](remote-access.md#optional-wireguard-site-to-site-azure--aws). Repeated student labs still need separate routing domains or unique address ranges. Tags identify ownership but do not enforce isolation.

## Platform outbound access limitations

This lab opts into default outbound on internal subnets only. Microsoft still supports nonprivate subnet opt-in for new VNets. The platform owns the egress IP and may change it; inbound sessions to internal VMs are not enabled. ICMP/fragmented traffic and some VM configurations have limitations. Use ordinary single-NIC VMs and verify HTTPS from each OS. This is not a guarantee of unlimited free data transfer. If changing an existing VM's subnet setting, stop/deallocate then start the VM.

Source: [Microsoft default outbound access documentation](https://learn.microsoft.com/en-us/azure/virtual-network/ip-services/default-outbound-access), checked December 6, 2026.

Only external has an IPv6 subnet. Trusted administrator IPv6 prefixes use a separate RDP rule; the internal management paths remain IPv4. See [compute lifecycle](compute.md) for the concrete hosts and addresses.

Optional Linux bastion and cross-cloud management rules are disabled by default. See [remote access](remote-access.md) for the complete rule matrix and configuration; these options provision no Linux VM.
