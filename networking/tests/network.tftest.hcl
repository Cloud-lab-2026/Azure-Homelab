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
