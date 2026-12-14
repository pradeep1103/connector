include "root" {
  path = find_in_parent_folders("root.hcl")
}

dependency "vpc" {
  config_path = "../../../network/vpc"
}

terraform {
  source = "../../../../../../modules/compute/vm"
}

inputs = {
  vm_name         = "app01"
  machine_type    = "e2-standard-2"
  zone            = "us-central1-a"

  network_self_link = dependency.vpc.outputs.vpc_self_link
  subnet_self_link  = dependency.vpc.outputs.subnet_self_link

  assign_public_ip = true

  boot_disk_image    = "projects/ubuntu-os-cloud/global/images/family/ubuntu-2404-lts-amd64"
  boot_disk_size_gb = 30
  boot_disk_type    = "pd-balanced"

  network_tags = [
    "connector-vm",
    "airflow-server"
  ]

  labels = {
    project     = "connector"
    environment = "dev"
    managed_by  = "terragrunt"
    application = "airflow"
  }

  deletion_protection = false
}
