resource "google_service_account" "vm_sa" {
  project      = var.project_id
  account_id   = "${var.vm_name}-sa"
  display_name = "Service account for ${var.vm_name}"
  description  = "Dedicated service account for VM ${var.vm_name}"
}

resource "google_compute_instance" "vm" {
  project      = var.project_id
  name         = var.vm_name
  machine_type = var.machine_type
  zone         = var.zone

  tags   = var.network_tags
  labels = var.labels

  boot_disk {
    initialize_params {
      image = var.boot_disk_image
      size  = var.boot_disk_size_gb
      type  = var.boot_disk_type
    }
  }

  network_interface {
    network    = var.network_self_link
    subnetwork = var.subnet_self_link

    dynamic "access_config" {
      for_each = var.assign_public_ip ? [1] : []

      content {}
    }
  }

  service_account {
    email  = google_service_account.vm_sa.email
    scopes = ["cloud-platform"]
  }

  metadata = var.metadata

  allow_stopping_for_update = true
  deletion_protection       = var.deletion_protection
}
