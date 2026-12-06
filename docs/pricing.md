# Estimated pricing and sizing recommendations

[Documentation index](README.md) · [README sizing table](../README.md)

## Estimate basis

Rates checked **December 5, 2026**, **USD**, Azure North Central US. These are public retail pay-as-you-go estimates, not a quote. No reservation, savings plan, Spot pricing, student credit, promotional allowance, negotiated discount or tax is included. Windows rates include Windows Server licensing, not SQL Server or other paid software. Linux assumes an image with no OS subscription surcharge.

Compute month = hourly rate × **730 running hours**. The classroom example uses **100 running hours per VM**. Round only after calculating totals. Storage remains provisioned for the full month in both examples. Prices, quotas and availability can change; check again before deployment.

## Recommended three-host lab

| Role | AMD size | RAM | OS disk recommendation | Compute/hour | 730 hours |
|---|---|---|---|---:|---:|
| Linux bastion | Standard_B2als_v2 | 4 GiB | 32 GiB Standard SSD | $0.0376 | $27.45 |
| Internal Linux | Standard_B2als_v2 | 4 GiB | 32 GiB Standard SSD | $0.0376 | $27.45 |
| Windows Server | Standard_B2as_v2 | 8 GiB | 128 GiB Standard SSD | $0.0844 | $61.61 |

All sizes have 2 vCPUs. Compute total: **$116.51** continuously, or **$15.96** at 100 hours each. Neither total includes storage or networking.

For comparison, B2as_v2 running Linux is $0.0752/hour ($54.90 at 730 hours). B2als_v2 with Windows is $0.0468/hour ($34.16); 8 GiB remains the recommended Windows default for usability.

Specify `StandardSSD_LRS` and disk sizes explicitly. Typical OS-image defaults are roughly 30 GiB for Linux and 127 GiB for Windows Server, but images vary. Our lab choices are 32/128 GiB. Azure managed disk capacity tiers and transaction charges are separate; the VM rate is not a VM-plus-disk bundle. Obtain current regional disk rates before treating this as a complete lab budget.

### Source and refresh method

- [Azure Retail Prices API documentation](https://learn.microsoft.com/en-us/rest/api/cost-management/retail-prices/azure-retail-prices)
- [Retail API endpoint](https://prices.azure.com/api/retail/prices)
- [AMD Basv2 specifications](https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/basv2-series)
- [Azure pricing calculator](https://azure.microsoft.com/en-us/pricing/calculator/)

Query the API with `armRegionName eq 'northcentralus'`, `serviceName eq 'Virtual Machines'`, `priceType eq 'Consumption'`, and the exact `armSkuName`. Select `Virtual Machines Basv2 Series` for Linux or `Virtual Machines Basv2 Series Windows` for Windows. Exclude Cloud Services products, Spot and Low Priority meters. Follow `NextPageLink` if returned. Currency is USD.

## Costs not included

The default empty-network build has an estimated **$0/month baseline resource charge**, excluding usage and account-specific policies. It creates no NAT Gateway, public IP, VM, disk, VPN, paid endpoint, or managed bastion. The earlier VM/storage estimates are optional future compute recommendations, not resources deployed now. Internal platform default outbound access adds no NAT/public-IP resource charge; ordinary internet data-transfer charges can still apply. Remote entry is not included. Additional traffic, snapshots, backups, paid OS images, logging/security services and taxes can add costs when workloads are introduced.

Azure B-series uses CPU credits and reduces performance to baseline when depleted. These sizes suit intermittent teaching exercises, not sustained heavy analysis or a large SIEM.

## Control spending

Set budget alerts before applying. For later compute, deallocate Azure VMs between sessions; merely closing SSH/RDP does not stop compute billing. Retained disks and any optional paid networking still cost money. Deploy only the hosts needed for each exercise. When upgrading an older deployment, verify that its NAT and public IP resources were actually deleted. Destroy future compute first because its NICs depend on the subnets.

Local LLMs must preserve the AMD size and storage recommendations in [AGENTS.md](../AGENTS.md), and refresh this table when intentionally changing defaults or pricing assumptions.

## Cost-minimal network revision — December 6, 2026

The two internal subnets now explicitly opt into Azure default outbound access. External remains disabled. No paid NAT or public-IP resource is added; bandwidth charges remain separate. Keep the agreed AMD sizes and standard SSD recommendations when compute is requested; do not launch all recommended hosts automatically.

[Azure Virtual Network pricing](https://azure.microsoft.com/en-us/pricing/details/virtual-network/) and [Azure outbound connectivity](https://learn.microsoft.com/en-us/azure/virtual-network/ip-services/default-outbound-access).

## Seven-host build (December 6, 2026)

The earlier three-host comparison is historical. The implemented default inventory is **three Windows Servers, three Rocky Linux VMs and one Windows 11 Enterprise jump host**. Multiply the unit prices by actual VM counts and running hours. The network stack still has no NAT; compute now explicitly adds jump-host public addressing. Windows 11 needs separate eligibility. Using the previously checked B2as_v2 base-compute rate of $0.0752/hour for that eligible client, the seven VMs total an estimated $322.08 compute at 730 hours each, or $44.12 at 100 hours each, excluding all disks and public IPs. Do not apply Windows Server license-included rates to the client. Azure public IP resources remain allocated until the stop-release workflow deletes them. Public IPv4 usage and any applicable IPv6 resource pricing must be checked in the regional calculator. A shutdown does not remove OS disks; retained disks remain billable.

Use [compute lifecycle](compute.md) to build only the needed groups, stop/deallocate between sessions, and destroy disposable systems. No new cloud prices were fetched for this inventory update; the earlier unit-price date still applies.
