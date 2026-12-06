variable "admin_password" {
  type        = string
  sensitive   = true
  description = "Windows administrator password; supply via TF_VAR_admin_password. Stored in protected Terraform state."
}
variable "enabled_servers" {
  type    = set(string)
  default = ["2019", "2022", "2025"]
  validation {
    condition     = length(setsubtract(var.enabled_servers, toset(["2019", "2022", "2025"]))) == 0
    error_message = "Supported servers: 2019, 2022, 2025."
  }
}
variable "image_versions" {
  type    = map(string)
  default = { "2019" = "latest", "2022" = "latest", "2025" = "latest" }
}
locals {
  skus      = { "2019" = "2019-datacenter-gensecond", "2022" = "2022-datacenter-azure-edition", "2025" = "2025-datacenter-azure-edition" }
  addresses = { "2019" = "172.16.20.19", "2022" = "172.16.20.22", "2025" = "172.16.20.25" }
}
resource "azurerm_network_interface" "vm" {
  for_each            = var.enabled_servers
  name                = "nic-win${each.key}"
  location            = azurerm_resource_group.compute.location
  resource_group_name = azurerm_resource_group.compute.name
  ip_configuration {
    name                          = "internal"
    private_ip_address_version    = "IPv4"
    subnet_id                     = local.network.subnet_ids["internal-windows"]
    private_ip_address_allocation = "Static"
    private_ip_address            = local.addresses[each.key]
  }
  tags = local.context.tags
}
resource "azurerm_windows_virtual_machine" "vm" {
  for_each              = var.enabled_servers
  name                  = "win${each.key}"
  computer_name         = "win${each.key}"
  location              = azurerm_resource_group.compute.location
  resource_group_name   = azurerm_resource_group.compute.name
  size                  = var.vm_size
  admin_username        = var.admin_username
  admin_password        = var.admin_password
  network_interface_ids = [azurerm_network_interface.vm[each.key].id]
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 128
  }
  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = local.skus[each.key]
    version   = var.image_versions[each.key]
  }
  tags = local.context.tags
}
output "vm_ids" { value = { for k, v in azurerm_windows_virtual_machine.vm : k => v.id } }
output "private_ipv4" { value = { for k, v in azurerm_network_interface.vm : k => v.private_ip_address } }
output "resource_group_name" { value = azurerm_resource_group.compute.name }
