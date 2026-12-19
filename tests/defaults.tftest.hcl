# Plan-time tests for the module. The provider is mocked, so no credentials, no features block,
# and no cloud calls are needed:
#   terraform init -backend=false && terraform test

mock_provider "azurerm" {}

variables {
  location          = "uksouth"
  resource_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01"

  scale_sets = {
    "vmssldoukststs01" = {
      sku       = "Standard_D2lds_v6"
      instances = 1

      source_image_simple = "Ubuntu2404"
      admin_username      = "azureuser"
      admin_ssh_keys      = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]

      network_interfaces = {
        "nic" = {
          ip_configurations = {
            "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" }
          }
        }
      }
    }
  }
}

# Secure defaults: SSH-only, Trusted Launch on, system-assigned identity, zone-redundant, catalog
# resolution, primary NIC auto-marked, user_data and custom_data base64-encoded by the module.
run "secure_defaults" {
  command = plan

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].disable_password_authentication == true
    error_message = "Scale sets should be SSH-only by default."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].secure_boot_enabled == true && azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].vtpm_enabled == true
    error_message = "Trusted Launch (secure boot + vTPM) should be on by default."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].identity[0].type == "SystemAssigned"
    error_message = "A system-assigned identity should be the default."
  }

  assert {
    condition     = tolist(azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].zones) == tolist(["1", "2", "3"])
    error_message = "Scale sets should be zone-redundant by default."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].source_image_reference[0].publisher == "Canonical"
    error_message = "source_image_simple should resolve through the catalog."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].network_interface[0].primary == true
    error_message = "A single NIC should be primary automatically."
  }

  assert {
    condition     = length(azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].boot_diagnostics) == 1
    error_message = "Managed boot diagnostics should be on by default."
  }
}

# custom_data and user_data are plain text in, base64 out.
run "encodes_userdata" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku                 = "Standard_D2lds_v6"
        source_image_simple = "Ubuntu2404"
        admin_username      = "azureuser"
        admin_ssh_keys      = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]
        custom_data         = "#cloud-config"
        user_data           = "echo hello"
        network_interfaces = {
          "nic" = {
            ip_configurations = { "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" } }
          }
        }
      }
    }
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].custom_data == base64encode("#cloud-config")
    error_message = "custom_data should be base64-encoded by the module."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].user_data == base64encode("echo hello")
    error_message = "user_data should be base64-encoded by the module."
  }
}

# The resource group is parsed from the id and exposed as an output.
run "parses_resource_group" {
  command = plan

  assert {
    condition     = output.resource_group_name == "rg-ldo-uks-tst-01"
    error_message = "resource_group_name should be parsed from resource_group_id."
  }
}

# Validation: no SSH keys with the SSH-only default is rejected.
run "rejects_missing_ssh_keys" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku                 = "Standard_D2lds_v6"
        source_image_simple = "Ubuntu2404"
        admin_username      = "azureuser"
        network_interfaces = {
          "nic" = {
            ip_configurations = { "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" } }
          }
        }
      }
    }
  }

  expect_failures = [var.scale_sets]
}

# Validation: spot-only fields demand priority = Spot.
run "rejects_spot_restore_on_regular" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku                 = "Standard_D2lds_v6"
        source_image_simple = "Ubuntu2404"
        admin_username      = "azureuser"
        admin_ssh_keys      = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]
        spot_restore        = {}
        network_interfaces = {
          "nic" = {
            ip_configurations = { "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" } }
          }
        }
      }
    }
  }

  expect_failures = [var.scale_sets]
}

# Validation: automatic OS upgrades need a health signal.
run "rejects_auto_os_upgrade_without_health" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku                         = "Standard_D2lds_v6"
        source_image_simple         = "Ubuntu2404"
        admin_username              = "azureuser"
        admin_ssh_keys              = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]
        automatic_os_upgrade_policy = {}
        network_interfaces = {
          "nic" = {
            ip_configurations = { "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" } }
          }
        }
      }
    }
  }

  expect_failures = [var.scale_sets]
}

# Validation: a rolling upgrade policy without Rolling mode is rejected.
run "rejects_rolling_policy_without_rolling_mode" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku                    = "Standard_D2lds_v6"
        source_image_simple    = "Ubuntu2404"
        admin_username         = "azureuser"
        admin_ssh_keys         = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]
        rolling_upgrade_policy = {}
        network_interfaces = {
          "nic" = {
            ip_configurations = { "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" } }
          }
        }
      }
    }
  }

  expect_failures = [var.scale_sets]
}

# Validation: an unknown catalog key fails the plan with the key list.
run "rejects_unknown_catalog_key" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku                 = "Standard_D2lds_v6"
        source_image_simple = "NotAnImage"
        admin_username      = "azureuser"
        admin_ssh_keys      = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]
        network_interfaces = {
          "nic" = {
            ip_configurations = { "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" } }
          }
        }
      }
    }
  }

  expect_failures = [azurerm_linux_virtual_machine_scale_set.this]
}

# azurerm 5 replaced the automatic OS upgrade policy's disable_automatic_rollback and
# enable_automatic_os_upgrade, and renamed the NIC's enable_* and the data disk's ultra_ssd_disk_*
# arguments. The module's keys must reach the new arguments, and an empty policy must keep the 4.x
# behaviour: rollback on, automatic OS upgrades on.
run "renamed_arguments_reach_resource" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku                         = "Standard_D2lds_v6"
        source_image_simple         = "Ubuntu2404"
        admin_username              = "azureuser"
        admin_ssh_keys              = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]
        health_probe_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/loadBalancers/lbi-ldo-uks-tst-01/probes/tcp-80"
        automatic_os_upgrade_policy = {}
        data_disks = [
          { disk_size_gb = 32, storage_account_type = "UltraSSD_LRS", disk_iops_read_write = 3000, disk_mbps_read_write = 125 }
        ]
        network_interfaces = {
          "nic" = {
            accelerated_networking_enabled = true
            ip_forwarding_enabled          = true
            ip_configurations              = { "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" } }
          }
        }
      }
    }
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].automatic_os_upgrade_policy[0].automatic_rollback_enabled == true
    error_message = "automatic_rollback_enabled should default to true (4.x: disable_automatic_rollback = false)."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].automatic_os_upgrade_policy[0].automatic_os_upgrade_enabled == true
    error_message = "automatic_os_upgrade_enabled should default to true, as enable_automatic_os_upgrade did."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].network_interface[0].accelerated_networking_enabled == true
    error_message = "accelerated_networking_enabled should reach the network interface."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].network_interface[0].ip_forwarding_enabled == true
    error_message = "ip_forwarding_enabled should reach the network interface."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].data_disk[0].disk_iops_read_write == 3000
    error_message = "disk_iops_read_write should reach the data disk."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].data_disk[0].disk_mbps_read_write == 125
    error_message = "disk_mbps_read_write should reach the data disk."
  }
}

run "rejects_the_4x_automatic_os_upgrade_keys" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku                         = "Standard_D2lds_v6"
        source_image_simple         = "Ubuntu2404"
        admin_username              = "azureuser"
        admin_ssh_keys              = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]
        health_probe_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/loadBalancers/lbi-ldo-uks-tst-01/probes/tcp-80"
        automatic_os_upgrade_policy = { disable_automatic_rollback = true }
        network_interfaces = {
          "nic" = {
            ip_configurations = { "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" } }
          }
        }
      }
    }
  }

  expect_failures = [var.scale_sets]
}

run "rejects_the_4x_ultra_ssd_disk_keys" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku                 = "Standard_D2lds_v6"
        source_image_simple = "Ubuntu2404"
        admin_username      = "azureuser"
        admin_ssh_keys      = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]
        data_disks          = [{ disk_size_gb = 32, ultra_ssd_disk_mbps_read_write = 125 }]
        network_interfaces = {
          "nic" = {
            ip_configurations = { "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" } }
          }
        }
      }
    }
  }

  expect_failures = [var.scale_sets]
}

# identity = { type = "None" } leaves the scale set without an identity block.
run "identity_none_omits_block" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku       = "Standard_D2lds_v6"
        instances = 1

        source_image_simple = "Ubuntu2404"
        admin_username      = "azureuser"
        admin_ssh_keys      = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]

        network_interfaces = {
          "nic" = {
            ip_configurations = {
              "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" }
            }
          }
        }

        identity = { type = "None" }
      }
    }
  }

  assert {
    condition     = length(azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].identity) == 0
    error_message = "identity None should omit the identity block."
  }
}

# A UserAssigned identity reaches the resource with its identity_ids.
run "identity_user_assigned_passes_through" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku       = "Standard_D2lds_v6"
        instances = 1

        source_image_simple = "Ubuntu2404"
        admin_username      = "azureuser"
        admin_ssh_keys      = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]

        network_interfaces = {
          "nic" = {
            ip_configurations = {
              "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" }
            }
          }
        }

        identity = {
          type         = "UserAssigned"
          identity_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-ldo-uks-tst-01"]
        }
      }
    }
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].identity[0].type == "UserAssigned" && length(azurerm_linux_virtual_machine_scale_set.this["vmssldoukststs01"].identity[0].identity_ids) == 1
    error_message = "A UserAssigned identity should pass through with its identity_ids."
  }
}

# A UserAssigned identity without identity_ids is refused at plan time.
run "rejects_user_assigned_identity_without_ids" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku       = "Standard_D2lds_v6"
        instances = 1

        source_image_simple = "Ubuntu2404"
        admin_username      = "azureuser"
        admin_ssh_keys      = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]

        network_interfaces = {
          "nic" = {
            ip_configurations = {
              "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" }
            }
          }
        }

        identity = { type = "UserAssigned" }
      }
    }
  }

  expect_failures = [var.scale_sets]
}

# identity_ids with a SystemAssigned identity is refused too.
run "rejects_identity_ids_with_system_assigned" {
  command = plan

  variables {
    scale_sets = {
      "vmssldoukststs01" = {
        sku       = "Standard_D2lds_v6"
        instances = 1

        source_image_simple = "Ubuntu2404"
        admin_username      = "azureuser"
        admin_ssh_keys      = [{ public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCtbmPhzCR+ZpI/Y4H1IvPEI+tvGT4R5ReLtj5QZVcRXJiRdIbYsb6sjaYu8JcR6vzSHAlJcx0zmcSP4SR7HqtuXbODv+OvVpBCoil9LWbCfOgOQ6XZ3oSFYe8lFllbFLiM7I+ok+s7Cygnu58fil7pDdBFrS7DZRjvT87RrOX0dp2LDNNN7LYFy5nwHvkBv9z36q9RFGcP4e0XDNtU0+LGnolz4oDWkJt/0POaHIxnJJX7ge0r0bReZq/t1XRr/RrhPYk6gkWsSkfbwwxGPA2UdxFRDVn2aMx6Hz8gQfcHRS2kEvKRMIgQfBOmB6OInLCLaUZRWm5YdEBZXwtdREor example" }]

        network_interfaces = {
          "nic" = {
            ip_configurations = {
              "internal" = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-01/subnets/snet-app-vnet-ldo-uks-tst-01" }
            }
          }
        }

        identity = {
          type         = "SystemAssigned"
          identity_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-ldo-uks-tst-01"]
        }
      }
    }
  }

  expect_failures = [var.scale_sets]
}
