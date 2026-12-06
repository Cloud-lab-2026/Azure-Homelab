resource "azurerm_resource_group" "lab" {
  name     = "rg-${var.lab_name}"
  location = var.location
  tags     = local.tags
}
resource "azurerm_virtual_network" "lab" {
  name                = "vnet-${var.lab_name}"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  address_space       = ["172.16.0.0/16", "fd00:172:16::/48"]
  tags                = local.tags
}
