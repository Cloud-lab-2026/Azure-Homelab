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

The network-only configuration creates billable infrastructure immediately: **one NAT Gateway and one public IP**. Gateway runtime and processing/data charges are excluded from the VM estimates. A future bastion also needs its own public IP. Internet egress, snapshots, backups, paid OS images, monitoring/log ingestion, managed security services and taxes are additional. Do not interpret the VM total as the full deployed lab total.

Azure B-series uses CPU credits and reduces performance to baseline when depleted. These sizes suit intermittent teaching exercises, not sustained heavy analysis or a large SIEM.

## Control spending

Set budget alerts before applying. For later compute, deallocate Azure VMs between sessions; merely closing SSH/RDP does not stop compute billing. Disks and networking can still cost money. Destroy the lab network when no longer needed and verify that NAT and public IP resources are gone. Destroy future compute first because its NICs depend on the subnets.

Local LLMs must preserve the AMD size and storage recommendations in [AGENTS.md](../AGENTS.md), and refresh this table when intentionally changing defaults or pricing assumptions.
