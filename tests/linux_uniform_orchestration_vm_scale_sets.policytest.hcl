policytest {
  targets = ["linux_uniform_orchestration_vm_scale_sets.policy.hcl"]
}

# What the module builds when only the required inputs are given.
resource "azurerm_linux_virtual_machine_scale_set" "module_defaults" {
  attrs = {
    disable_password_authentication = true
    secure_boot_enabled             = true
    vtpm_enabled                    = true
  }
}

resource "azurerm_linux_virtual_machine_scale_set" "passwords_allowed" {
  expect_failure = true
  attrs = {
    disable_password_authentication = false
    secure_boot_enabled             = true
    vtpm_enabled                    = true
  }
}

resource "azurerm_linux_virtual_machine_scale_set" "secure_boot_off" {
  expect_failure = true
  attrs = {
    disable_password_authentication = true
    secure_boot_enabled             = false
    vtpm_enabled                    = true
  }
}

# azurerm does not ask Azure for secure boot when it is not set.
resource "azurerm_linux_virtual_machine_scale_set" "secure_boot_not_set" {
  expect_failure = true
  attrs = {
    disable_password_authentication = true
    secure_boot_enabled             = null
    vtpm_enabled                    = true
  }
}

resource "azurerm_linux_virtual_machine_scale_set" "vtpm_off" {
  expect_failure = true
  attrs = {
    disable_password_authentication = true
    secure_boot_enabled             = true
    vtpm_enabled                    = false
  }
}

# The same goes for the vTPM.
resource "azurerm_linux_virtual_machine_scale_set" "vtpm_not_set" {
  expect_failure = true
  attrs = {
    disable_password_authentication = true
    secure_boot_enabled             = true
    vtpm_enabled                    = null
  }
}
