# Local GitHub federation workflow

This local Terraform workflow uses Azure CLI authentication. It reads every
repository name from `../github/repositories.tfvars.json`, creates one Entra
application and service principal per repository, creates `plan` and `apply`
OIDC federated credentials, and assigns Contributor at each repository's
configured subscription scope.

Run from PowerShell:

```powershell
az login
cd bootstrap/github-federation
./run-local.ps1
```

The script requires Azure CLI login, initializes Terraform, creates a plan,
and prompts before apply. Update each repository's `azure_subscription_id`
and `entra_application_name` in `repositories.tfvars.json` before a real
apply. The current test values use `alz-mgmnt-sp` / `alz-conn-sp` and two
different dummy GUIDs.

The first Azure CLI login must have permission to create Entra applications,
service principals, federated credentials, and role assignments. The role
assignment scope is `/subscriptions/<repository azure_subscription_id>`.
