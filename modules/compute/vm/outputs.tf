output "instance_name" {
  value = google_compute_instance.vm.name
}

output "instance_id" {
  value = google_compute_instance.vm.instance_id
}

output "internal_ip" {
  value = google_compute_instance.vm.network_interface[0].network_ip
}

output "public_ip" {
  value = try(google_compute_instance.vm.network_interface[0].access_config[0].nat_ip, null)
}

output "service_account_email" {
  value = google_service_account.vm_sa.email
}

output "zone" {
  value = google_compute_instance.vm.zone
}
