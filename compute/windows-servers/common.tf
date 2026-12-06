resource "azurerm_resource_group" "compute" {
  name     = "rg-${local.context.lab_name}-windows-servers"
  location = local.context.location
  tags     = local.context.tags
}
variable "admin_username" {
  type    = string
  default = "labadmin"
}
variable "vm_size" {
  type    = string
  default = "Standard_B2as_v2"
}
