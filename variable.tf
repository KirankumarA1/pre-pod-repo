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
  default     = "Standard_D2s_v5"
}
variable "admin_name" {
  default = "adminuser"
}
variable "admin_password" {
  description = "Windows VM administrator password"
  type        = string
  sensitive   = true
}
<<<<<<< HEAD
=======

>>>>>>> c2da014 (Azure Terraform two Windows VMs)
