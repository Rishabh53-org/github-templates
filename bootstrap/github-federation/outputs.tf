output "application_client_ids" {
  description = "Client IDs for the repository Entra applications."
  value       = { for repository_name, application in azuread_application.repository : repository_name => application.client_id }
}

output "service_principal_object_ids" {
  description = "Object IDs for the repository service principals."
  value       = { for repository_name, service_principal in azuread_service_principal.repository : repository_name => service_principal.object_id }
}

output "federated_credential_subjects" {
  description = "OIDC subjects configured for plan and apply."
  value       = { for key, credential in azuread_application_federated_identity_credential.repository : key => credential.subject }
}
