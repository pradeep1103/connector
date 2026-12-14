resource "google_compute_firewall" "allow_ssh" {
  name        = "connector-allow-ssh"
  project     = var.project_id
  network     = var.network_self_link
  description = "Allow SSH from approved public IP addresses"

  direction     = "INGRESS"
  priority      = 1000
  source_ranges = var.source_ranges
  target_tags   = ["connector-vm"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_firewall" "allow_airflow" {
  name        = "connector-allow-airflow"
  project     = var.project_id
  network     = var.network_self_link
  description = "Allow Airflow UI from approved public IP addresses"

  direction     = "INGRESS"
  priority      = 1000
  source_ranges = var.source_ranges
  target_tags   = ["airflow-server"]

  allow {
    protocol = "tcp"
    ports    = ["8080"]
  }
}
