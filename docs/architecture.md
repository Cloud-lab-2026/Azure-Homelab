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

## Traffic paths

```text
Trusted admin IPv4/IPv6 (RDP only)
          |
          | SSH or RDP, only to the bastion
          v
external subnet: Windows jump host
          |                  |
          | TCP 22           | TCP 3389
          v                  v
internal-linux         internal-windows

Outbound internet:
internal Linux/Windows -> Azure platform default outbound -> internet
external -> default outbound disabled
```

No NAT Gateway or public IP resource is created. Internal subnets explicitly enable platform default outbound access; external remains disabled. The jump-host NIC uses private IP `172.16.0.10`; the compute root allocates this address when applied. The jump-host compute stack supplies public IPv4/IPv6 for trusted RDP. Default outbound access is an intentional lab cost choice; it is not a fixed-egress production design.

## Security rules

| Initiator | Destination | Allowed new connection |
|---|---|---|
| `admin_cidrs` / `admin_ipv6_cidrs` | Jump host | TCP 3389 |
| Future bastion | internal-linux | TCP 22 |
| Future bastion | internal-windows | TCP 3389 |
| Internal Linux/Windows | Internet | NSGs allow outbound traffic; platform default outbound enabled |
| External | Internet | NSGs allow outbound traffic; default outbound disabled |
| Other hosts/subnets | Internal hosts | No additional inbound allowance |

Rules are stateful: replies to permitted connections do not need separate inbound ephemeral-port rules. A per-subnet NSG explicitly overrides Azure’s default VNet inbound allow. Approved management rules have higher priority. Azure platform defaults, including the load-balancer service-tag rule, remain; this is not an application firewall.

`admin_cidrs = []` creates no inbound administrator rule. Populate it only with trusted public ranges. The Windows jump host accepts only administrator RDP; it initiates SSH/RDP internally. No internal public IPs or direct internet-originating management access to internal hosts are planned.

DNS and OS firewall configuration still matter. An AD exercise needs explicitly designed DNS, Kerberos, LDAP, SMB and other domain traffic; this baseline does not yet enable domain joining. ICMP is not opened, so failed ping is not proof that SSH/RDP routing is broken.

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

Both cloud networks use the same `/16`; connecting them or multiple identical student labs requires an explicit addressing/routing redesign. Tags identify ownership but do not enforce tenant isolation.

## Platform outbound access limitations

This lab opts into default outbound on internal subnets only. Microsoft still supports nonprivate subnet opt-in for new VNets. The platform owns the egress IP and may change it; inbound sessions to internal VMs are not enabled. ICMP/fragmented traffic and some VM configurations have limitations. Use ordinary single-NIC VMs and verify HTTPS from each OS. This is not a guarantee of unlimited free data transfer. If changing an existing VM's subnet setting, stop/deallocate then start the VM. No live VM operations were performed for this change.

Source: [Microsoft default outbound access documentation](https://learn.microsoft.com/en-us/azure/virtual-network/ip-services/default-outbound-access), checked December 6, 2026. This corrects the earlier assumption that new deployments could not opt in.

Only external has an IPv6 subnet. Trusted administrator IPv6 prefixes use a separate RDP rule; the internal management paths remain IPv4. See [compute lifecycle](compute.md) for the concrete hosts and addresses.
