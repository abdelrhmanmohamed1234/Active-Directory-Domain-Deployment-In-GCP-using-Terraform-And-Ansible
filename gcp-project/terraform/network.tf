resource "google_compute_network" "vpc_identity" {
  name                    = "vpc-identity"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnet_identity" {
  name          = "subnet-identity"
  ip_cidr_range = "10.0.1.0/24"
  region        = var.region
  network       = google_compute_network.vpc_identity.id
}

resource "google_compute_network" "vpc_clients" {
  name                    = "vpc-clients"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnet_clients" {
  name          = "subnet-clients"
  ip_cidr_range = "10.0.2.0/24"
  region        = var.region
  network       = google_compute_network.vpc_clients.id
}

resource "google_compute_network_peering" "peering_identity_to_clients" {
  name         = "identity-to-clients"
  network      = google_compute_network.vpc_identity.id
  peer_network = google_compute_network.vpc_clients.id
}

resource "google_compute_network_peering" "peering_clients_to_identity" {
  name         = "clients-to-identity"
  network      = google_compute_network.vpc_clients.id
  peer_network = google_compute_network.vpc_identity.id
}


resource "google_compute_firewall" "allow_iap_global" {
  name    = "allow-iap-global"
  network = google_compute_network.vpc_identity.name 

  allow {
    protocol = "tcp"
    ports    = ["22", "3389", "5985", "5986"]
  }

  source_ranges = ["35.235.240.0/20"]
}

resource "google_compute_firewall" "allow_iap_clients" {
  name    = "allow-iap-clients"
  network = google_compute_network.vpc_clients.name

  allow {
    protocol = "tcp"
    ports    = ["22", "3389", "5985", "5986"]
  }

  source_ranges = ["35.235.240.0/20"]
}

resource "google_compute_firewall" "allow_bastion_as_controller" {
  name    = "allow-bastion-as-controller"
  network = google_compute_network.vpc_identity.name

  allow {
    protocol = "all"
  }

  source_ranges = ["10.0.1.2/32"]
}

resource "google_compute_firewall" "allow_internal_peering_clients" {
  name    = "allow-internal-peering-clients"
  network = google_compute_network.vpc_clients.name

  allow {
    protocol = "tcp"
    ports    = ["22", "5985", "5986"]
  }

  source_ranges = ["10.0.1.0/24"]
}

resource "google_compute_firewall" "allow_all_internal" {
  name    = "allow-all-internal"
  network = google_compute_network.vpc_identity.name

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  source_ranges = ["10.0.0.0/16"]
}

resource "google_compute_firewall" "allow_my_ip_ssh" {
  name    = "allow-my-ip-ssh"
  network = google_compute_network.vpc_identity.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
}

# Ensure the clients network allows WinRM from the Identity network
resource "google_compute_firewall" "allow_winrm_to_clients" {
  name    = "allow-winrm-to-clients"
  network = google_compute_network.vpc_clients.name

  allow {
    protocol = "tcp"
    ports    = ["5985", "5986"]
  }

  # Allow the Bastion IP or the entire Identity Subnet
  source_ranges = ["10.0.1.0/24"]
}

resource "google_compute_router" "router_clients" {
  name    = "router-clients"
  network = google_compute_network.vpc_clients.name
  region  = "us-central1"
}

resource "google_compute_router_nat" "nat_clients" {
  name                               = "nat-clients"
  router                             = google_compute_router.router_clients.name
  region                             = "us-central1"
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
}

resource "google_compute_firewall" "allow_peering_full_access" {
  name    = "allow-peering-full-access"
  network = google_compute_network.vpc_clients.name

  allow {
    protocol = "all"
  }

  source_ranges = ["10.0.1.0/24"]
}
