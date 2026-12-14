locals {
  env_vars = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  )

  project_id  = local.env_vars.locals.project_id
  environment = local.env_vars.locals.environment
  region      = local.env_vars.locals.region
  zone        = local.env_vars.locals.zone
  bucket_name = local.env_vars.locals.bucket_name
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<EOF
terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }
}

provider "google" {
  project = "${local.project_id}"
  region  = "${local.region}"
  zone    = "${local.zone}"
}
EOF
}

remote_state {
  backend = "gcs"

  config = {
    bucket = local.bucket_name
    prefix = "terraform-state/${path_relative_to_include()}"
  }
}

inputs = {
  project_id  = local.project_id
  environment = local.environment
  region      = local.region
  zone        = local.zone
}
