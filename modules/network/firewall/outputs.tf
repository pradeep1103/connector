output "ssh_firewall_name" {
  value = google_compute_firewall.allow_ssh.name
}

output "airflow_firewall_name" {
  value = google_compute_firewall.allow_airflow.name
}
