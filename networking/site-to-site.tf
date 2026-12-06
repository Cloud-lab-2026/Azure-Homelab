variable "enable_site_to_site" {
  description = "Opt in to WireGuard cross-cloud routes and management rules; requires separately configured Linux bastion."
  type        = bool
  default     = false
  validation {
    condition     = !var.enable_site_to_site || (var.enable_linux_bastion_access && length(var.wireguard_client_cidrs) > 0)
    error_message = "Site-to-site requires Linux bastion rules and the peer public IPv4 /32 in wireguard_client_cidrs."
  }
}
resource "azurerm_route_table" "wireguard" {
  count               = var.enable_site_to_site ? 1 : 0
  name                = "rt-${var.lab_name}-wireguard"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  tags                = local.tags
}
resource "azurerm_route" "aws" {
  count                  = var.enable_site_to_site ? 1 : 0
  name                   = "AwsViaWireGuard"
  resource_group_name    = azurerm_resource_group.lab.name
  route_table_name       = azurerm_route_table.wireguard[0].name
  address_prefix         = "172.17.0.0/16"
  next_hop_type          = "VirtualAppliance"
  next_hop_in_ip_address = "172.16.0.11"
}
resource "azurerm_subnet_route_table_association" "wireguard" {
  for_each       = var.enable_site_to_site ? local.subnets : {}
  subnet_id      = azurerm_subnet.lab[each.key].id
  route_table_id = azurerm_route_table.wireguard[0].id
}
resource "azurerm_network_security_rule" "site_management" {
  for_each                    = var.enable_site_to_site ? { internal-linux = "22", internal-windows = "3389" } : {}
  name                        = "AllowAwsJumpManagement"
  priority                    = 123
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = each.value
  source_address_prefixes     = ["172.17.0.10/32", "172.17.0.11/32"]
  destination_address_prefix  = local.subnets[each.key]
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.lab[each.key].name
}
resource "azurerm_network_security_rule" "site_transit" {
  count                       = var.enable_site_to_site ? 1 : 0
  name                        = "AllowJumpTransitToAws"
  priority                    = 124
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_ranges     = ["22", "3389"]
  source_address_prefixes     = ["172.16.0.10/32", "172.16.0.11/32"]
  destination_address_prefix  = "172.17.0.0/16"
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.lab["external"].name
}
