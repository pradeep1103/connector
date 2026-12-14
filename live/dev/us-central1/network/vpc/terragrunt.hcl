include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../../../modules/network/vpc"
}

inputs = {
  vpc_name    = "connector-vpc"
  subnet_name = "connector-subnet-us-central1"
  subnet_cidr = "10.20.0.0/24"
}
