output "resource_group_name" { value = azurerm_resource_group.lab.name }
output "virtual_network_id" { value = azurerm_virtual_network.lab.id }
output "subnet_ids" { value = { for name, subnet in azurerm_subnet.lab : name => subnet.id } }
output "network_security_group_ids" { value = { for name, nsg in azurerm_network_security_group.lab : name => nsg.id } }
output "nat_public_ip" { value = azurerm_public_ip.nat.ip_address }
output "bastion_private_ip" {
  description = "Reserved by convention only; future bastion NIC must use this static IP."
  value       = "172.16.0.10"
}
