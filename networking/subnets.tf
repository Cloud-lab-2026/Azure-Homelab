resource "azurerm_subnet" "lab" {
  for_each                        = local.subnets
  name                            = each.key
  resource_group_name             = azurerm_resource_group.lab.name
  virtual_network_name            = azurerm_virtual_network.lab.name
  address_prefixes                = [each.value]
  default_outbound_access_enabled = false
}
