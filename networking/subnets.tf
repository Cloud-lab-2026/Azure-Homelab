resource "azurerm_subnet" "lab" {
  for_each                        = local.subnets
  name                            = each.key
  resource_group_name             = azurerm_resource_group.lab.name
  virtual_network_name            = azurerm_virtual_network.lab.name
  address_prefixes                = each.key == "external" ? [each.value, "fd00:172:16::/64"] : [each.value]
  default_outbound_access_enabled = each.key != "external"
}
