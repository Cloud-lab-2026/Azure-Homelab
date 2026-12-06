variable "ssh_public_key" { type = string }
variable "enabled_servers" {
  type    = set(string)
  default = ["rocky01", "rocky02", "rocky03"]
  validation {
    condition     = length(setsubtract(var.enabled_servers, toset(["rocky01", "rocky02", "rocky03"]))) == 0
    error_message = "Use rocky01, rocky02 and/or rocky03."
  }
}
variable "image_version" {
  type    = string
  default = "latest"
}
locals { addresses = { rocky01 = "172.16.10.11", rocky02 = "172.16.10.12", rocky03 = "172.16.10.13" } }
resource "azurerm_network_interface" "vm" {
  for_each            = var.enabled_servers
  name                = "nic-${each.key}"
  location            = azurerm_resource_group.compute.location
  resource_group_name = azurerm_resource_group.compute.name
  ip_configuration {
    name                          = "internal"
    private_ip_address_version    = "IPv4"
    subnet_id                     = local.network.subnet_ids["internal-linux"]
    private_ip_address_allocation = "Static"
    private_ip_address            = local.addresses[each.key]
  }
  tags = local.context.tags
}
resource "azurerm_linux_virtual_machine" "vm" {
  for_each                        = var.enabled_servers
  name                            = each.key
  computer_name                   = each.key
  location                        = azurerm_resource_group.compute.location
  resource_group_name             = azurerm_resource_group.compute.name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  disable_password_authentication = true
  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }
  network_interface_ids = [azurerm_network_interface.vm[each.key].id]
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 32
  }
  source_image_reference {
    publisher = "resf"
    offer     = "rockylinux-x86_64"
    sku       = "9-base"
    version   = var.image_version
  }
  plan {
    publisher = "resf"
    product   = "rockylinux-x86_64"
    name      = "9-base"
  }
  custom_data = base64encode("#cloud-config\nssh_pwauth: false\nruncmd:\n  - [systemctl, enable, --now, sshd]\n")
  tags        = local.context.tags
}
output "vm_ids" { value = { for k, v in azurerm_linux_virtual_machine.vm : k => v.id } }
output "private_ipv4" { value = { for k, v in azurerm_network_interface.vm : k => v.private_ip_address } }
output "resource_group_name" { value = azurerm_resource_group.compute.name }
