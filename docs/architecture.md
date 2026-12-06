# Network architecture and future compute

[Documentation index](README.md) · [Operations](operations.md)

## Design goal

One independent student/team lab, built from scratch in North Central US (`northcentralus`). The current root creates networking only. It does not discover or adopt pre-existing networks. The initial three subnets are empty; no bastion host is deployed yet.

| Object | CIDR | Future role |
|---|---|---|
| VNet | `172.16.0.0/16` | Lab boundary |
| external | `172.16.0.0/24` | Bastion and explicitly approved public-facing hosts |
| internal-linux | `172.16.10.0/24` | Linux lab targets |
| internal-windows | `172.16.20.0/24` | Windows lab targets |

All other address ranges remain unallocated. The subnet names are labels; they do not install an OS or enforce which OS can be deployed.

## Traffic paths

```text
Trusted admin (future access path required)
          |
          | SSH or RDP, only to the bastion
          v
external subnet: future bastion
          |                  |
          | TCP 22           | TCP 3389
          v                  v
internal-linux         internal-windows

Outbound internet:
all three subnets -> no general internet egress in this baseline
```

No NAT Gateway or public IP is created. Default outbound access remains disabled, so the system internet route alone does not provide general internet connectivity. The future bastion must use private IP `172.16.0.10`; this address is reserved by convention, not an existing NIC. A remote access path and any internet access must be designed separately, with their costs stated. Do not enable legacy implicit outbound access as a free-connectivity workaround.

## Security rules

| Initiator | Destination | Allowed new connection |
|---|---|---|
| `admin_cidrs` | Future bastion | TCP 22 and TCP 3389 |
| Future bastion | internal-linux | TCP 22 |
| Future bastion | internal-windows | TCP 3389 |
| Any lab role | Internet | Security rules allow outbound traffic; no private-host egress path is provisioned |
| Other hosts/subnets | Internal hosts | No additional inbound allowance |

Rules are stateful: replies to permitted connections do not need separate inbound ephemeral-port rules. A per-subnet NSG explicitly overrides Azure’s default VNet inbound allow. Approved management rules have higher priority. Azure platform defaults, including the load-balancer service-tag rule, remain; this is not an application firewall.

`admin_cidrs = []` creates no inbound administrator rule. Populate it only with trusted public ranges. Both management ports are prepared so either a Linux or Windows jump host can be selected; later compute should run only the intended service and can narrow the unused port. No internal public IPs or direct internet-originating management access to internal hosts are planned.

DNS and OS firewall configuration still matter. An AD exercise needs explicitly designed DNS, Kerberos, LDAP, SMB and other domain traffic; this baseline does not yet enable domain joining. ICMP is not opened, so failed ping is not proof that SSH/RDP routing is broken.

## Which security controls belong here?

Subnet NSGs and the VNet belong in `networking/`. Application-specific rules can be added deliberately during a compute exercise. If NIC NSGs are added later, traffic must pass both the subnet and NIC controls; a NIC allow cannot override a subnet deny.

## Future compute integration

Create a separate `compute/` Terraform root only when requested. Pass the output subnet/security IDs as explicit inputs or use an intentionally secured shared-state design. The current local state is not a multi-user state service.

- Linux bastion/server: `Standard_B2als_v2`, AMD x86-64, 2 vCPU, 4 GiB, 32 GiB OS disk.
- Windows Server/jump host: `Standard_B2as_v2`, AMD x86-64, 2 vCPU, 8 GiB, 128 GiB OS disk.
- Storage: `StandardSSD_LRS`.
- Use the exact bastion private IP `172.16.0.10`; allow internal management only from it.
- Select appropriate x86-64 images and verify regional availability/quota; VM recommendations are not deployment-capacity guarantees.

A Linux SSH bastion can tunnel RDP. A Windows jump host can provide a remote desktop and SSH client. This VM-based design is different from the managed Azure Bastion service; that paid service and its dedicated subnet are not part of this build.

## State and isolation

Each repository is an independent Git repository and Terraform root. A new clone has no knowledge of existing resources until supplied with the correct state/backend. Never run an unconnected second clone against the same intended deployment: it may create duplicates. Terraform state contains ownership mappings and potentially sensitive values, even when no passwords are currently defined.

Both cloud networks use the same `/16`; connecting them or multiple identical student labs requires an explicit addressing/routing redesign. Tags identify ownership but do not enforce tenant isolation.
