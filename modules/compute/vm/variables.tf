variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "vm_name" {
  description = "Name of the VM; also determines its dedicated service account name"
  type        = string
}

variable "machine_type" {
  description = "GCP machine type"
  type        = string
  default     = "e2-standard-2"
}

variable "zone" {
  description = "GCP zone"
  type        = string
}

variable "network_self_link" {
  description = "VPC self link"
  type        = string
}

variable "subnet_self_link" {
  description = "Subnet self link"
  type        = string
}

variable "assign_public_ip" {
  description = "Whether to assign an ephemeral public IP"
  type        = bool
  default     = false
}

variable "network_tags" {
  description = "Network tags used by firewall rules"
  type        = list(string)
  default     = []
}

variable "boot_disk_image" {
  description = "Boot disk image"
  type        = string
  default     = "projects/ubuntu-os-cloud/global/images/family/ubuntu-2404-lts-amd64"
}

variable "boot_disk_size_gb" {
  description = "Boot disk size in GB"
  type        = number
  default     = 30
}

variable "boot_disk_type" {
  description = "Boot disk type"
  type        = string
  default     = "pd-balanced"
}

variable "labels" {
  description = "GCP resource labels"
  type        = map(string)
  default     = {}
}

variable "metadata" {
  description = "Optional VM metadata"
  type        = map(string)
  default     = {}
}

variable "deletion_protection" {
  description = "Enable VM deletion protection"
  type        = bool
  default     = false
}
