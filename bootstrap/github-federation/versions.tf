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
  subscription_id = values(var.repositories)[0].azure_subscription_id
  use_cli         = true

  features {}
}
