mock_provider "azurerm" {}
override_data {
  target = data.terraform_remote_state.network
  values = { outputs = { "compute_context" = { "lab_name" = "test-lab", "tags" = { "Owner" = "test" }, "admin_access_configured" = true, "subscription_id" = "00000000-0000-0000-0000-000000000000", "location" = "northcentralus" }, "subnet_ids" = { "external" = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet/subnets/external", "internal-linux" = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet/subnets/internal-linux", "internal-windows" = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet/subnets/internal-windows" }, "security_group_ids" = { "bastion" = "sg-0123456789abcde00", "internal-linux" = "sg-0123456789abcde01", "internal-windows" = "sg-0123456789abcde02" } } }
}
variables {
  admin_password                   = "TestOnly-NotARealPassword!123"
  windows_client_license_confirmed = true
}
run "default_topology" {
  command = plan
  assert {
    condition     = length(azurerm_public_ip.jump) == 2 && azurerm_public_ip.jump["IPv4"].ip_version == "IPv4" && azurerm_public_ip.jump["IPv6"].ip_version == "IPv6" && azurerm_windows_virtual_machine.jump.secure_boot_enabled && azurerm_windows_virtual_machine.jump.vtpm_enabled
    error_message = "Default VM count, address isolation, disk or credit policy is incorrect."
  }
}
run "release_public_ips_keeps_vm" {
  command = plan
  variables { public_access_enabled = false }
  assert {
    condition     = length(azurerm_public_ip.jump) == 0 && azurerm_windows_virtual_machine.jump.size == "Standard_B2as_v2"
    error_message = "Disabling public access must remove IP resources while retaining the configured VM."
  }
}
run "require_client_license" {
  command = plan
  variables { windows_client_license_confirmed = false }
  expect_failures = [azurerm_windows_virtual_machine.jump]
}
