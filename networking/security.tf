resource "azurerm_network_security_group" "lab" {
  for_each            = local.subnets
  name                = "nsg-${var.lab_name}-${each.key}"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  tags                = local.tags
}
resource "azurerm_subnet_network_security_group_association" "lab" {
  for_each                  = local.subnets
  subnet_id                 = azurerm_subnet.lab[each.key].id
  network_security_group_id = azurerm_network_security_group.lab[each.key].id
}
resource "azurerm_network_security_rule" "internet_out" {
  for_each                    = local.subnets
  name                        = "AllowInternetOutbound"
  priority                    = 200
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "Internet"
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.lab[each.key].name
}
# Override Azure's built-in broad VNet inbound allow rule.
resource "azurerm_network_security_rule" "deny_lateral" {
  for_each                    = local.subnets
  name                        = "DenyUnapprovedLabInbound"
  priority                    = 4000
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "VirtualNetwork"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.lab[each.key].name
}
resource "azurerm_network_security_rule" "admin_bastion" {
  count                       = length(var.admin_cidrs) > 0 ? 1 : 0
  name                        = "AllowTrustedAdminToBastion"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_ranges     = ["3389"]
  source_address_prefixes     = sort(tolist(var.admin_cidrs))
  destination_address_prefix  = "172.16.0.10"
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.lab["external"].name
}
resource "azurerm_network_security_rule" "bastion_internal" {
  for_each                    = { internal-linux = "22", internal-windows = "3389" }
  name                        = "AllowBastionManagement"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = each.value
  source_address_prefix       = "172.16.0.10/32"
  destination_address_prefix  = local.subnets[each.key]
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.lab[each.key].name
}

resource "azurerm_network_security_rule" "admin_bastion_ipv6" {
  count                       = length(var.admin_ipv6_cidrs) > 0 ? 1 : 0
  name                        = "AllowTrustedIPv6RDP"
  priority                    = 101
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "3389"
  source_address_prefixes     = sort(tolist(var.admin_ipv6_cidrs))
  destination_address_prefix  = "fd00:172:16::/64"
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.lab["external"].name
}
