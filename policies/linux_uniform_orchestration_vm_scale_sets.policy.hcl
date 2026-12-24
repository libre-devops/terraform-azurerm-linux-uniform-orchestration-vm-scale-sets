# The secure defaults of this module's Linux scale sets. In an HCP Terraform or Terraform Enterprise policy
# set they check every azurerm_linux_virtual_machine_scale_set in a plan, whichever module or resource
# block it comes from.
policy {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

resource_policy "azurerm_linux_virtual_machine_scale_set" "ssh_keys_only" {
  enforcement_level = "advisory"

  enforce {
    condition     = attrs.disable_password_authentication == true
    error_message = "Set disable_password_authentication to true and use admin_ssh_key, so that nobody can get in by guessing a password."
  }
}

resource_policy "azurerm_linux_virtual_machine_scale_set" "secure_boot_on" {
  enforcement_level = "advisory"

  enforce {
    condition     = attrs.secure_boot_enabled == true
    error_message = "Set secure_boot_enabled to true, so that the instances start only signed boot loaders, kernels and drivers. Ignore this for an image, driver or VM size that does not support it; changing it replaces the scale set."
  }
}

resource_policy "azurerm_linux_virtual_machine_scale_set" "vtpm_on" {
  enforcement_level = "advisory"

  enforce {
    condition     = attrs.vtpm_enabled == true
    error_message = "Set vtpm_enabled to true, so that the boot of each instance is measured and can be checked. Ignore this for an image or VM size that does not support it; changing it replaces the scale set."
  }
}
