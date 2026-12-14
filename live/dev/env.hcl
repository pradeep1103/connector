locals {
  project_id  = "connector-logic-project"
  environment = "dev"
  region      = "us-central1"
  zone        = "us-central1-a"

  bucket_name = "connector-logic-project-674537709413"

  common_labels = {
    project     = "connector"
    environment = "dev"
    managed_by  = "terragrunt"
  }
}
