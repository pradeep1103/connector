include "root" {
  path = find_in_parent_folders("root.hcl")
}

dependency "vpc" {
  config_path = "../vpc"
}

terraform {
  source = "../../../../../modules/network/firewall"
}

inputs = {
  network_self_link = dependency.vpc.outputs.vpc_self_link

  source_ranges = [
    "203.0.113.25/32"
  ]
}
