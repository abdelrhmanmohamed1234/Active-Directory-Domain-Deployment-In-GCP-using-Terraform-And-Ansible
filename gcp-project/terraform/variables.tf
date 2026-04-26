variable "project_id" {
  description = "The GCP Project ID"
  type        = string
  default     = "gcp-project-493814"
}

variable "region" {
  default = "us-central1"
}

variable "zone" {
  default = "us-central1-a"
}

variable "my_ip" {
  description = "Your local public IP address"
  type        = string
  default     = "192.168.1.48/32"   
}

variable "ssh_user" {
  default = "ansible"
}
