# Mock provider: these tests never contact Azure or provision resources.
mock_provider "azurerm" {}
variables {
  subscription_id = "00000000-0000-0000-0000-000000000000"
  owner           = "test"
}
run "closed_management_and_internal_default_outbound" {
  command = plan
  assert {
    condition     = length(azurerm_subnet.lab) == 3 && azurerm_subnet.lab["internal-linux"].default_outbound_access_enabled && azurerm_subnet.lab["internal-windows"].default_outbound_access_enabled && !azurerm_subnet.lab["external"].default_outbound_access_enabled
    error_message = "Only the two internal subnets must opt into platform default outbound access."
  }
  assert {
    condition     = length(azurerm_network_security_rule.admin_bastion) == 0
    error_message = "Empty admin CIDRs must not create inbound management access."
  }
  assert {
    condition     = alltrue([for r in azurerm_network_security_rule.bastion_internal : r.source_address_prefix == "172.16.0.10/32" && r.priority < 4000]) && azurerm_network_security_rule.bastion_internal["internal-linux"].destination_port_range == "22" && azurerm_network_security_rule.bastion_internal["internal-windows"].destination_port_range == "3389"
    error_message = "Only the designated bastion may initiate Linux SSH and Windows RDP."
  }
  assert {
    condition     = length(azurerm_network_security_rule.deny_lateral) == 3 && alltrue([for r in azurerm_network_security_rule.deny_lateral : r.access == "Deny" && r.source_address_prefix == "VirtualNetwork"])
    error_message = "The default broad VNet inbound allow must be overridden in every subnet."
  }
}
run "trusted_admin" {
  command = plan
  variables { admin_cidrs = ["203.0.113.10/32"] }
  assert {
    condition     = length(azurerm_network_security_rule.admin_bastion) == 1 && azurerm_network_security_rule.admin_bastion[0].destination_address_prefix == "172.16.0.10" && toset(azurerm_network_security_rule.admin_bastion[0].source_address_prefixes) == toset(["203.0.113.10/32"])
    error_message = "Trusted administrator access must target only the bastion."
  }
}
run "reject_world_open_admin" {
  command = plan
  variables { admin_cidrs = ["0.0.0.0/0"] }
  expect_failures = [var.admin_cidrs]
}

run "reject_world_open_ipv6" {
  command = plan
  variables { admin_ipv6_cidrs = ["::/0"] }
  expect_failures = [var.admin_ipv6_cidrs]
}

run "remote_access_disabled_by_default" {
  command = plan
  assert {
    condition     = length(azurerm_network_security_rule.wireguard) == 0 && length(azurerm_route_table.wireguard) == 0 && length(azurerm_network_security_rule.linux_bastion_internal) == 0
    error_message = "Optional access and routes must stay disabled; address plan must match the cloud."
  }
}
run "wireguard_site_routing" {
  command = plan
  variables {
    enable_linux_bastion_access = true
    wireguard_client_cidrs      = ["203.0.113.20/32"]
    enable_site_to_site         = true

  }
  assert {
    condition     = azurerm_route.aws[0].address_prefix == "172.17.0.0/16" && azurerm_route.aws[0].next_hop_in_ip_address == "172.16.0.11" && length(azurerm_subnet_route_table_association.wireguard) == 3 && azurerm_network_security_rule.wireguard[0].protocol == "Udp" && azurerm_network_security_rule.wireguard[0].destination_port_range == "51820" && azurerm_network_security_rule.wireguard[0].destination_address_prefix == "172.16.0.11/32" && azurerm_network_security_rule.site_management["internal-linux"].destination_port_range == "22" && toset(azurerm_network_security_rule.site_management["internal-linux"].source_address_prefixes) == toset(["172.17.0.10/32", "172.17.0.11/32"])
    error_message = "Site routes and WireGuard rules must use the exact router, peer range and management ports."
  }
}
run "reject_world_open_wireguard" {
  command = plan
  variables { wireguard_client_cidrs = ["0.0.0.0/0"] }
  expect_failures = [var.wireguard_client_cidrs]
}
run "reject_site_without_router" {
  command = plan
  variables { enable_site_to_site = true }
  expect_failures = [var.enable_site_to_site]
}
