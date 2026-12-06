# Optional Linux bastion is documented, not provisioned by this repository.
variable "enable_linux_bastion_access" {
  description = "Enable firewall rules for an optional external Linux bastion at 172.16.0.11; does not create a VM."
  type        = bool
  default     = false
}
variable "wireguard_client_cidrs" {
  description = "Trusted public IPv4 clients for WireGuard UDP 51820; empty leaves WireGuard ingress closed."
  type        = set(string)
  default     = []
  validation {
    condition     = alltrue([for cidr in var.wireguard_client_cidrs : can(cidrnetmask(cidr)) && try(tonumber(split("/", cidr)[1]) >= 24, false)])
    error_message = "Use IPv4 /24 or narrower; prefer each client's public /32."
  }
}

resource "azurerm_network_security_rule" "wireguard" {
  count                       = var.enable_linux_bastion_access && length(var.wireguard_client_cidrs) > 0 ? 1 : 0
  name                        = "AllowTrustedWireGuard"
  priority                    = 120
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Udp"
  source_port_range           = "*"
  destination_port_range      = "51820"
  source_address_prefixes     = sort(tolist(var.wireguard_client_cidrs))
  destination_address_prefix  = "172.16.0.11/32"
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.lab["external"].name
}
resource "azurerm_network_security_rule" "linux_bastion_bootstrap" {
  count                       = var.enable_linux_bastion_access ? 1 : 0
  name                        = "AllowWindowsJumpToLinuxBastion"
  priority                    = 121
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefix       = "172.16.0.10/32"
  destination_address_prefix  = "172.16.0.11/32"
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.lab["external"].name
}
resource "azurerm_network_security_rule" "linux_bastion_internal" {
  for_each                    = var.enable_linux_bastion_access ? { internal-linux = "22", internal-windows = "3389" } : {}
  name                        = "AllowLinuxBastionManagement"
  priority                    = 122
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = each.value
  source_address_prefix       = "172.16.0.11/32"
  destination_address_prefix  = local.subnets[each.key]
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.lab[each.key].name
}
