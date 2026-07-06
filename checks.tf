# Post-plan sanity checks: informational (warn), they never fail an apply.

check "has_scale_sets" {
  assert {
    condition     = length(var.scale_sets) > 0
    error_message = "No scale sets are defined: the module call creates nothing."
  }
}

# Password auth is an explicit opt-out of the SSH-only default; make it visible.
check "password_auth_optins_are_visible" {
  assert {
    condition     = alltrue([for s in values(var.scale_sets) : coalesce(s.disable_password_authentication, true)])
    error_message = "At least one scale set enables password authentication: prefer SSH keys (the default)."
  }
}

# Trusted Launch opt-outs are worth seeing too: every catalog image supports it.
check "trusted_launch_optouts_are_visible" {
  assert {
    condition     = alltrue([for s in values(var.scale_sets) : s.secure_boot_enabled && s.vtpm_enabled])
    error_message = "At least one scale set turns off secure boot or vTPM (Trusted Launch): the defaults are on for a reason."
  }
}

# Automatic instance repair without a health signal never repairs anything.
check "instance_repair_has_health_signal" {
  assert {
    # try() guards the null side: 1.9 evaluates both || operands.
    condition = alltrue([
      for s in values(var.scale_sets) :
      !try(s.automatic_instance_repair.enabled, false) || s.health_probe_id != null || anytrue([
        for e in values(s.extensions) : e.type == "ApplicationHealthLinux"
      ])
    ])
    error_message = "At least one scale set enables automatic_instance_repair without a health signal (health_probe_id or an ApplicationHealthLinux extension)."
  }
}
