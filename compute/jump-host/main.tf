variable "admin_password" {
  type      = string
  sensitive = true
}
variable "windows_client_license_confirmed" {
  description = "Confirm eligibility for Windows 11 Azure licensing/dev-test rights before deploying."
  type        = bool
  default     = false
}
variable "public_access_enabled" {
  description = "False detaches and deletes both public IP resources while retaining the VM/NIC/disks."
  type        = bool
  default     = true
}
variable "image_sku" {
  type    = string
  default = "win11-24h2-ent"
}
variable "image_version" {
  type    = string
  default = "latest"
}
resource "azurerm_public_ip" "jump" {
  for_each            = var.public_access_enabled ? toset(["IPv4", "IPv6"]) : toset([])
  name                = "pip-jump-${lower(each.key)}"
  location            = azurerm_resource_group.compute.location
  resource_group_name = azurerm_resource_group.compute.name
  allocation_method   = "Static"
  sku                 = "Standard"
  ip_version          = each.key
  tags                = local.context.tags
}
resource "azurerm_network_interface" "jump" {
  name                = "nic-jump"
  location            = azurerm_resource_group.compute.location
  resource_group_name = azurerm_resource_group.compute.name
  ip_configuration {
    name                          = "ipv4"
    primary                       = true
    subnet_id                     = local.network.subnet_ids["external"]
    private_ip_address_allocation = "Static"
    private_ip_address            = "172.16.0.10"
    private_ip_address_version    = "IPv4"
    public_ip_address_id          = var.public_access_enabled ? azurerm_public_ip.jump["IPv4"].id : null
  }
  ip_configuration {
    name                          = "ipv6"
    subnet_id                     = local.network.subnet_ids["external"]
    private_ip_address_allocation = "Dynamic"
    private_ip_address_version    = "IPv6"
    public_ip_address_id          = var.public_access_enabled ? azurerm_public_ip.jump["IPv6"].id : null
  }
  tags = local.context.tags
}
resource "azurerm_windows_virtual_machine" "jump" {
  name                  = "jump-win11"
  computer_name         = "jump-win11"
  location              = azurerm_resource_group.compute.location
  resource_group_name   = azurerm_resource_group.compute.name
  size                  = var.vm_size
  admin_username        = var.admin_username
  admin_password        = var.admin_password
  network_interface_ids = [azurerm_network_interface.jump.id]
  license_type          = "Windows_Client"
  secure_boot_enabled   = true
  vtpm_enabled          = true
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 128
  }
  source_image_reference {
    publisher = "MicrosoftWindowsDesktop"
    offer     = "windows-11"
    sku       = var.image_sku
    version   = var.image_version
  }
  lifecycle {
    precondition {
      condition     = var.windows_client_license_confirmed
      error_message = "Verify Windows 11 Azure eligibility and set windows_client_license_confirmed = true."
    }
    precondition {
      condition     = !var.public_access_enabled || local.context.admin_access_configured
      error_message = "Configure trusted admin_cidrs or admin_ipv6_cidrs in networking before exposing the jump host."
    }
  }
  tags = local.context.tags
}
output "vm_ids" { value = { jump = azurerm_windows_virtual_machine.jump.id } }
output "resource_group_name" { value = azurerm_resource_group.compute.name }
output "public_addresses" { value = { for k, v in azurerm_public_ip.jump : k => v.ip_address } }
output "private_ipv4" { value = "172.16.0.10" }
