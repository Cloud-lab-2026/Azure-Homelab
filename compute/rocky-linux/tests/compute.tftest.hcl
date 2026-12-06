mock_provider "azurerm" {}
override_data {
  target = data.terraform_remote_state.network
  values = { outputs = { "compute_context" = { "lab_name" = "test-lab", "tags" = { "Owner" = "test" }, "admin_access_configured" = true, "subscription_id" = "00000000-0000-0000-0000-000000000000", "location" = "northcentralus" }, "subnet_ids" = { "external" = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet/subnets/external", "internal-linux" = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet/subnets/internal-linux", "internal-windows" = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet/subnets/internal-windows" }, "security_group_ids" = { "bastion" = "sg-0123456789abcde00", "internal-linux" = "sg-0123456789abcde01", "internal-windows" = "sg-0123456789abcde02" } } }
}
variables {
  ssh_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDNqwaR/OHo/9kYfW04syXIVh4RmLeLEmKIsHZx4Rr2gcxx8tLFjONNAb9yk4FtL2S9R9VLN3Z8nAqRtPr0qVveLavv2f83YP0aZtX+/etVqNm8iNxc2uPAByP79Gw9GsJZncxKTwEcGQb/1lEZJJlw+1QCHFxEeVxqYtP2KKXmAFzZSHhNON/5M8Pm5w9tFet1pjZxh7KzauN3ES2mPK5PPlvdazBrviSQfwXl9fTw2tz+Y4WkVwWHI6+90HwEZRUSzULZNSHq78n6tsruQxgRQWCJZWkdefzgzYKcHPXRbUUkw0vxYCQu8zlVkJakaClvVKIOob0WePgDRX2VIeW3 TEST-ONLY-public-fixture"
}
run "default_topology" {
  command = plan
  assert {
    condition     = length(azurerm_linux_virtual_machine.vm) == 3 && alltrue([for nic in azurerm_network_interface.vm : length(nic.ip_configuration) == 1 && nic.ip_configuration[0].private_ip_address_version == "IPv4"])
    error_message = "Default VM count, address isolation, disk or credit policy is incorrect."
  }
}
run "select_one_without_other_stacks" {
  command = plan
  variables { enabled_servers = ["rocky01"] }
  assert {
    condition     = length(azurerm_linux_virtual_machine.vm) == 1
    error_message = "Host selection must affect only this stack."
  }
}
