locals {
  repository_names = toset(keys(var.repositories))
  environments     = ["plan", "apply"]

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

resource "azuread_application" "repository" {
  for_each = local.repository_names

  display_name     = var.repositories[each.key].entra_application_name
  sign_in_audience = "AzureADMyOrg"
}

resource "azuread_service_principal" "repository" {
  for_each = local.repository_names

  client_id = azuread_application.repository[each.key].client_id
}

resource "azuread_application_federated_identity_credential" "repository" {
  for_each = local.federated_credentials

  application_id = azuread_application.repository[each.value.repository_name].id
  display_name   = "github-actions-${each.value.environment_name}"
  description    = "GitHub Actions OIDC for ${each.value.repository_name} ${each.value.environment_name}."
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "repo:${var.github_owner}/${each.value.repository_name}:environment:${each.value.environment_name}"
}

resource "azurerm_role_assignment" "alz_management" {
  provider = azurerm.alz_management

  scope                = "/subscriptions/${var.repositories["alz-management"].azure_subscription_id}"
  role_definition_name = "Contributor"
  principal_id         = azuread_service_principal.repository["alz-management"].object_id
}

resource "azurerm_role_assignment" "alz_connectivity" {
  provider = azurerm.alz_connectivity

  scope                = "/subscriptions/${var.repositories["alz-connectivity"].azure_subscription_id}"
  role_definition_name = "Contributor"
  principal_id         = azuread_service_principal.repository["alz-connectivity"].object_id
}
