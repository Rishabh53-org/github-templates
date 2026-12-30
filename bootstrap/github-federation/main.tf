locals {
  repository_names = toset(keys(var.repositories))
  environments     = ["prod"]

  federated_credentials = {
    for item in flatten([
      for repository_name in local.repository_names : [
        for environment_name in local.environments : {
          key              = "${repository_name}::${environment_name}"
          repository_name  = repository_name
          environment_name = environment_name
        }
      ]
    ]) : item.key => item
  }
}

data "azuread_client_config" "current" {}

resource "azuread_application" "repository" {
  for_each = local.repository_names

  display_name     = var.repositories[each.key].entra_application_name
  sign_in_audience = "AzureADMyOrg"
  owners           = [data.azuread_client_config.current.object_id]
}

resource "azuread_service_principal" "repository" {
  for_each = local.repository_names

  client_id = azuread_application.repository[each.key].client_id
}

resource "azuread_application_federated_identity_credential" "repository" {
  for_each = local.federated_credentials

  application_id = azuread_application.repository[each.value.repository_name].id
  display_name   = "github-action"
  description    = "GitHub Actions OIDC for ${each.value.repository_name} ${each.value.environment_name}."
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "repo:${var.github_owner}/Hoya:${each.value.repository_name}:${each.value.environment_name}"
}

resource "azurerm_role_assignment" "repository" {
  for_each = local.repository_names

  scope                = "/subscriptions/${var.repositories[each.key].azure_subscription_id}"
  role_definition_name = "Contributor"
  principal_id         = azuread_service_principal.repository[each.key].object_id
}
