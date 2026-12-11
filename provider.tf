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
    storage_account_name = "stdemo1213"
    container_name       = "renucontainer"
    key                  = "terraform.tfstate"

    use_cli          = true
    use_azuread_auth = true
  }
}
