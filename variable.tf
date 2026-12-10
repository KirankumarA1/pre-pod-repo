variable "location" {
  type    = string
  default = "South India"
}
variable "address_space" {
  default = "10.0.0.0/16"
}
variable "subnet_address" {
  default = "10.0.1.0/24"
}
variable "vm_size" {
  description = "Windows VM size"
  default     = "Standard_D2s_v3"
}
variable "admin_name" {
  default = "adminuser"
}
variable "admin_password" {
  default = "Koratagere*123"
}
