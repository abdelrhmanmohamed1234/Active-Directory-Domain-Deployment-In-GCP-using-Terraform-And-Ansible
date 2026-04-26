output "bastion_public_ip" {
  value = google_compute_instance.bastion.network_interface[0].access_config[0].nat_ip
}

output "private_ips" {
  value = {
    dc         = google_compute_instance.dc_vm.network_interface[0].network_ip
    ubuntu     = google_compute_instance.ubuntu_vm.network_interface[0].network_ip
    rhel       = google_compute_instance.rhel_vm.network_interface[0].network_ip
    win_client = google_compute_instance.win_client_vm.network_interface[0].network_ip
  }
}
