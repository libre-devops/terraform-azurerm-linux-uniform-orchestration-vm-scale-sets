<!--
  Header for the complete example README. Edit this file, then run `just docs`
  (or ./Sort-LdoTerraform.ps1 -IncludeExamples) to regenerate the section between the markers.
  The example's main.tf is embedded into the README automatically (see .terraform-docs.yml).
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="200">
    </picture>
  </a>
</div>

# Complete example

The full appliable surface: a uniform Linux scale set joined to a private load balancer backend
pool (the private-lb module) with an Application Health extension, automatic instance repair, an
automatic OS upgrade policy, a scale-in policy, termination notification, a data disk brought up as LVM
and mounted by cloud-init (cloud-init.yaml: package installs plus an idempotent LVM setup script),
user_data, and accelerated networking. Spot with spot_restore and rolling upgrades
are covered by the mocked tests instead: legal to apply, hostage to capacity and upgrade timing in
a short-lived E2E. The environment comes from the Terraform workspace (`terraform.workspace`), not
a variable. Run it with `just e2e complete`, which applies the stack then always destroys it.

[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
