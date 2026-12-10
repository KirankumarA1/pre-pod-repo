terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.57.0"
    }
  }
}

provider "azurerm" {
  features {}
}
terraform {
  backend "azurerm" {
    resource_group_name  = "devops_rg"
    storage_account_name = "renuterraformstate2026"
    container_name       = "terraform-state"
    key                  = "terraform.tfstate"
  }
}
