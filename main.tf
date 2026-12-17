# Resource Group
resource "azurerm_resource_group" "rg" {
  name     = local.rg_name
  location = var.location
}

# Virtual Network
resource "azurerm_virtual_network" "vnet" {
  name                = local.vnet_name
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  address_space       = [var.address_space]
}

# Subnet
resource "azurerm_subnet" "subnet1" {
  name                 = local.subnet_name
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = [var.subnet_address]
}

# NAT Gateway Public IP
resource "azurerm_public_ip" "nat_ip" {
  name = local.nat_ip_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# NAT Gateway
resource "azurerm_nat_gateway" "nat" {
  name                = local.nat_name
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  sku_name            = "Standard"
}

# Associate Public IP with NAT Gateway
resource "azurerm_nat_gateway_public_ip_association" "nat_assoc" {
  nat_gateway_id       = azurerm_nat_gateway.nat.id
  public_ip_address_id = azurerm_public_ip.nat_ip.id
}

# Associate NAT Gateway with Subnet
resource "azurerm_subnet_nat_gateway_association" "subnet_nat" {
  subnet_id      = azurerm_subnet.subnet1.id
  nat_gateway_id = azurerm_nat_gateway.nat.id
}

# Network Security Group
resource "azurerm_network_security_group" "nsg" {
  name                = local.nsg_name
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "Allow-HTTP"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-RDP"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Azure_Loadbalncer_"
    direction                  = "Inbound"
    priority                   = 120
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# Associate NSG with Subnet
resource "azurerm_subnet_network_security_group_association" "nsg_assoc" {
  subnet_id                 = azurerm_subnet.subnet1.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# Route Table
resource "azurerm_route_table" "rt" {
  name                = local.route_table_name
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name

  route {
    name           = "default-route"
    address_prefix = "0.0.0.0/0"
    next_hop_type  = "Internet"
  }
}

# Associate Route Table with Subnet
resource "azurerm_subnet_route_table_association" "rt_assoc" {
  subnet_id      = azurerm_subnet.subnet1.id
  route_table_id = azurerm_route_table.rt.id
}

# Two VM Public IPs
resource "azurerm_public_ip" "vm_ip" {
  count = 2

  name                = "${local.vm_ip_name}-${count.index + 1}"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# Two Network Interfaces
resource "azurerm_network_interface" "nic" {
  count = 2

  name                = "${local.nic_name}-${count.index + 1}"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet1.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vm_ip[count.index].id
  }
}
# Availibility set for the vms
resource "azurerm_availability_set" "avset"{
  resource_group_name = azurerm_resource_group.rg.name
  name = local.avset_name
  location = var.location

  platform_fault_domain_count = 2
  platform_update_domain_count = 2

   managed = true
}
# Two Windows Virtual Machines
resource "azurerm_windows_virtual_machine" "vm" {
  count = 2

  name                = "${local.vm_name}-${count.index + 1}"
  computer_name       = "demo1win${count.index + 1}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location

  size           = var.vm_size
  admin_username = var.admin_name
  admin_password = var.admin_password

  network_interface_ids = [
    azurerm_network_interface.nic[count.index].id
  ]
  availability_set_id = azurerm_availability_set.avset.id

  os_disk {
    name                 = "${local.os_disk_name}-${count.index + 1}"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-datacenter-azure-edition"
    version   = "latest"
  }
}
# install IIS server on the vm
resource "azurerm_virtual_machine_extension" "iis" {
  name  = local.iis_name
  virtual_machine_id = azurerm_windows_virtual_machine.vm[0].id
  publisher = "Microsoft.compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  settings = <<SETTINGS
    {
      "commandToExecute": "powershell -ExecutionPolicy Unrestricted -Command \"Install-WindowsFeature -Name Web-Server -IncludeManagementTools\""
    }
  SETTINGS
}
# Load Balancer Public IP
resource "azurerm_public_ip" "lb_ip" {
  name                = local.LB_ip_name
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# Azure Load Balancer
resource "azurerm_lb" "lb" {
  name                = local.LB_name
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                 = "frontend-ip"
    public_ip_address_id = azurerm_public_ip.lb_ip.id
  }
}

# Backend Pool
resource "azurerm_lb_backend_address_pool" "backend" {
  name            = local.LB_BP_name
  loadbalancer_id = azurerm_lb.lb.id
}

# Add Both VM NICs to Backend Pool
resource "azurerm_network_interface_backend_address_pool_association" "backend_assoc" {
  count = 2

  network_interface_id    = azurerm_network_interface.nic[count.index].id
  ip_configuration_name   = "internal"
  backend_address_pool_id = azurerm_lb_backend_address_pool.backend.id
}

# Health Probe
resource "azurerm_lb_probe" "probe" {
  name            = local.LB_HP_name
  loadbalancer_id = azurerm_lb.lb.id
  protocol        = "Tcp"
  port            = 80
}

# Load Balancer Rule
resource "azurerm_lb_rule" "rule" {
  name            = local.LB_rule_name
  loadbalancer_id = azurerm_lb.lb.id
  protocol      = "Tcp"
  frontend_port = 80
  backend_port  = 80

  frontend_ip_configuration_name = "frontend-ip"

  backend_address_pool_ids = [
    azurerm_lb_backend_address_pool.backend.id
  ]

  probe_id = azurerm_lb_probe.probe.id
}

# Load Balancer Public IP Output
output "loadbalancer_public_ip" {
  value = azurerm_public_ip.lb_ip.ip_address
}
resource "azurerm_storage_account" "storage" {
  name                     = local.st_name
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = local.storage_account_tier
  account_replication_type = local.storage_account_replication_type
  account_kind             = local.storage_account_kind

  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  public_network_access_enabled = true
}
# storage container
resource "azurerm_storage_container" "container" {
  name                  = local.st_cont_name
  storage_account_id    = azurerm_storage_account.storage.id
  container_access_type = "blob" 
}
data "azurerm_storage_account" "storage_details" {
  name                = azurerm_storage_account.storage.name
  resource_group_name = azurerm_resource_group.rg.name
}

data "azurerm_storage_account_sas" "storage_sas" {
  connection_string = data.azurerm_storage_account.storage_details.primary_connection_string

  https_only    = true
  signed_version = "2022-11-02"

  start  = "2026-12-14T00:00:00Z"
  expiry = "2026-12-15T00:00:00Z"

  services {
    blob  = true
    file  = false
    queue = false
    table = false
  }

  resource_types {
    service   = false
    container = true
    object    = true
  }

 permissions {
  read    = true
  write   = true
  delete  = false
  list    = true
  add     = false
  create  = true
  update  = false
  process = false
  tag     = false
  filter  = false
}
}