# Estimated pricing and sizing recommendations

[Documentation index](README.md) · [README sizing table](../README.md)

## Estimate basis

Rates checked **December 5, 2026**, **USD**, Azure North Central US. These are public retail pay-as-you-go estimates, not a quote. No reservation, savings plan, Spot pricing, student credit, promotional allowance, negotiated discount or tax is included. Windows rates include Windows Server licensing, not SQL Server or other paid software. Linux assumes an image with no OS subscription surcharge.

Compute month = hourly rate × **730 running hours**. The classroom example uses **100 running hours per VM**. Round only after calculating totals. Storage remains provisioned for the full month in both examples. Prices, quotas and availability can change; check again before deployment.

## Recommended seven-host lab

| Role | Count | AMD size | OS disk each | Compute/hour each |
|---|---:|---|---|---:|
| Rocky Linux 9 | 3 | Standard_B2als_v2 | 32 GiB Standard SSD | $0.0376 |
| Windows Server 2019/2022/2025 | 3 | Standard_B2as_v2 | 128 GiB Standard SSD | $0.0844 |
| Windows 11 jump host | 1 | Standard_B2as_v2 | 128 GiB Standard SSD | $0.0752 base compute |

All sizes have 2 vCPUs; Linux has 4 GiB RAM and Windows has 8 GiB. Compute totals are **$322.08** at 730 hours each or **$44.12** at 100 hours each. Windows 11 requires eligible licensing. Disks and networking are excluded.

For comparison, B2as_v2 running Linux is $0.0752/hour ($54.90 at 730 hours). B2als_v2 with Windows is $0.0468/hour ($34.16); 8 GiB remains the recommended Windows default for usability.

Specify `StandardSSD_LRS` and disk sizes explicitly. Typical OS-image defaults are roughly 30 GiB for Linux and 127 GiB for Windows Server, but images vary. Our lab choices are 32/128 GiB. Azure managed disk capacity tiers and transaction charges are separate; the VM rate is not a VM-plus-disk bundle. Obtain current regional disk rates before treating this as a complete lab budget.

### Source and refresh method

- [Azure Retail Prices API documentation](https://learn.microsoft.com/en-us/rest/api/cost-management/retail-prices/azure-retail-prices)
- [Retail API endpoint](https://prices.azure.com/api/retail/prices)
- [AMD Basv2 specifications](https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/basv2-series)
- [Azure pricing calculator](https://azure.microsoft.com/en-us/pricing/calculator/)

Query the API with `armRegionName eq 'northcentralus'`, `serviceName eq 'Virtual Machines'`, `priceType eq 'Consumption'`, and the exact `armSkuName`. Select `Virtual Machines Basv2 Series` for Linux or `Virtual Machines Basv2 Series Windows` for Windows. Exclude Cloud Services products, Spot and Low Priority meters. Follow `NextPageLink` if returned. Currency is USD.

## Costs not included

The default empty-network build has an estimated **$0/month baseline resource charge**, excluding usage and account-specific policies. It creates no NAT Gateway, public IP, VM, disk, VPN, paid endpoint, or managed bastion. Applying the compute roots provisions billable VMs, disks and jump-host public IPv4. Internal platform default outbound access adds no NAT/public-IP resource charge; ordinary internet data-transfer charges can still apply. Remote entry is not included. Additional traffic, snapshots, backups, paid OS images, logging/security services and taxes can add costs when workloads are introduced.

Azure B-series uses CPU credits and reduces performance to baseline when depleted. These sizes suit intermittent teaching exercises, not sustained heavy analysis or a large SIEM.

## Control spending

Set budget alerts before applying. For later compute, deallocate Azure VMs between sessions; merely closing SSH/RDP does not stop compute billing. Retained disks and any optional paid networking still cost money. Deploy only the hosts needed for each exercise. Destroy future compute first because its NICs depend on the subnets.

Local LLMs must preserve the AMD size and storage recommendations in [AGENTS.md](../AGENTS.md), and refresh this table when intentionally changing defaults or pricing assumptions.

## Seven-host build (December 6, 2026)

The implemented default inventory is **three Windows Servers, three Rocky Linux VMs and one Windows 11 Enterprise jump host**. Multiply the unit prices by actual VM counts and running hours. The network stack still has no NAT; compute adds jump-host public addressing. Windows 11 needs separate eligibility. Using the previously checked B2as_v2 base-compute rate of $0.0752/hour for that eligible client, the seven VMs total an estimated $322.08 compute at 730 hours each, or $44.12 at 100 hours each, excluding all disks and public IPs. Do not apply Windows Server license-included rates to the client. Azure public IP resources remain allocated until the stop-release workflow deletes them. Public IPv4 is billable; public IPv6 has no address charge. See the network cost verification below. A shutdown does not remove OS disks; retained disks remain billable.

Use [compute lifecycle](compute.md) to build only the needed groups, stop/deallocate between sessions, and destroy disposable systems. Compute and storage estimates retain the December 5, 2026 price-check date.

## Network cost verification — December 6, 2026

Reviewed resource declarations in `networking/` and network settings in all three `compute/` roots against provider pricing. **All resources declared in the standalone networking root have no standing resource charge. The complete lab is not a zero-cost network:** the jump-host public IPv4 is billable and traffic can incur usage charges. Free credits are not assumed.

| Configured construct | Charge |
|---|---|
| VNet, three subnets, address ranges | $0 |
| Subnet NSGs, rules and associations | $0 |
| Resource groups, ordinary NICs and private addresses | $0 |
| Internal platform default outbound access | $0 resource charge; bandwidth separate |
| Jump-host Standard static public IPv4 | **Billable**, including while deallocated, until deleted |
| Jump-host public IPv6 | $0 address charge |

Sources: [Virtual Network pricing](https://azure.microsoft.com/en-us/pricing/details/virtual-network/), [network security groups (no charge)](https://learn.microsoft.com/en-us/azure/virtual-network/network-security-groups-overview), [public IP pricing and billing lifecycle](https://azure.microsoft.com/en-us/pricing/details/ip-addresses/), [IPv6 pricing](https://learn.microsoft.com/en-us/azure/virtual-network/ip-services/ipv6-overview), and [bandwidth pricing](https://azure.microsoft.com/en-us/pricing/details/bandwidth/).

The public IP pricing page confirms IPv4 billing but renders the regional numeric rate dynamically; an exact North Central US rate was not independently retrieved during this check. Do not budget that address at zero. Use the regional calculator for its current rate. The `stop-release` workflow deletes the jump public IP resources; ordinary shutdown or deallocation does not release them.

No managed NAT, load balancer, VPN gateway, managed bastion, peering, paid endpoint, flow-log destination or paid network-monitoring service is declared. This is a source/configuration and published-pricing check, not an audit of deployed resources or an account bill. VM and disk charges are separate.

## Optional Linux VPN bastion

The documented Linux bastion adds one VM using the Linux default size, a 32-GiB disk and a public IPv4 for the WireGuard endpoint. It is not part of the seven-host totals and is not automatically provisioned. Enabling the optional NSG/SG rules and static routes adds no standing network-resource fee; cross-cloud traffic, public IPv4, VM and storage are billable. Tailscale plan eligibility must be checked separately. See [remote access](remote-access.md).
