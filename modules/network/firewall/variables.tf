variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "network_self_link" {
  description = "Self link of the VPC network"
  type        = string
}

variable "source_ranges" {
  description = "Approved source CIDR ranges"
  type        = list(string)
}
