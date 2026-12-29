terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azuread" {
  use_cli = true
}

provider "azurerm" {
  alias           = "alz_management"
  subscription_id = var.repositories["alz-management"].azure_subscription_id
  use_cli         = true

  features {}
}

provider "azurerm" {
  alias           = "alz_connectivity"
  subscription_id = var.repositories["alz-connectivity"].azure_subscription_id
  use_cli         = true

  features {}
}
