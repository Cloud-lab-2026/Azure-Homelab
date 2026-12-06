output "resource_group_name" { value = azurerm_resource_group.lab.name }
output "virtual_network_id" { value = azurerm_virtual_network.lab.id }
output "subnet_ids" { value = { for name, subnet in azurerm_subnet.lab : name => subnet.id } }
output "network_security_group_ids" { value = { for name, nsg in azurerm_network_security_group.lab : name => nsg.id } }
output "bastion_private_ip" {
  description = "Reserved by convention only; future bastion NIC must use this static IP."
  value       = "172.16.0.10"
}

output "compute_context" {
  value = {
    subscription_id         = var.subscription_id
    location                = var.location
    lab_name                = var.lab_name
    tags                    = local.tags
    admin_access_configured = length(var.admin_cidrs) + length(var.admin_ipv6_cidrs) > 0
  }
}
