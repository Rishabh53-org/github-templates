# GitHub Actions workflow bootstrap

The manually dispatched workflow creates or updates one or more GitHub
repositories and copies the files configured in
[`bootstrap/github/repositories.tfvars.json`](./bootstrap/github/repositories.tfvars.json).
Repository names, copied file names and source paths, and reusable workflow
settings are all configured there. The workflow does not copy Terraform source
files or deploy Azure resources.

## What gets copied

The example configures `alz-management` and `alz-connectivity` with:

- `.github/workflows/ci.yaml` and `.github/workflows/cd.yaml` from the ALZ
  GitHub Actions caller workflows under
  `alz-accelerator-test/output/bootstrap/v7.3.2/alz/github/actions/terraform/main/workflows`.
- `.github/workflows/ci-template.yaml` and
  `.github/workflows/cd-template.yaml` in the shared repository named by
  `workflow_template_repository`, from the corresponding ALZ reusable
  workflows under `.../actions/terraform/templates/workflows`.

The caller workflows use the reusable workflows in the shared repository.
That shared repository must already exist and be accessible to GitHub Actions.
The PAT must have permission to write files to it and to every target
repository.

## Branch protection and environments

The repository/file workflow manages branch protection. A separate workflow,
**Create repository environments and values**, manages environments,
variables, and secrets.

Each repository entry in `repositories.tfvars.json` can define:

- `branch_protection`: the `main` branch policy, required PR approval count,
  required status checks, and merge protections.
- `environments`: a map of environment names to `variables` and `secrets`
  lists. The example configures `plan` and `apply` environments.

The environment workflow creates environment variables from
`environment_variable_values` in `repositories.tfvars.json`. The test
configuration already contains test values. Its JSON shape is:

```json
{
  "alz-mg-policy": {
    "plan": {
      "AZURE_CLIENT_ID": "<client-id>",
      "AZURE_TENANT_ID": "<tenant-id>",
      "AZURE_SUBSCRIPTION_ID": "<subscription-id>",
      "BACKEND_AZURE_RESOURCE_GROUP_NAME": "<resource-group>",
      "BACKEND_AZURE_STORAGE_ACCOUNT_NAME": "<storage-account>",
      "BACKEND_AZURE_STORAGE_ACCOUNT_CONTAINER_NAME": "<container>"
    },
    "apply": {
      "AZURE_CLIENT_ID": "<client-id>",
      "AZURE_TENANT_ID": "<tenant-id>",
      "AZURE_SUBSCRIPTION_ID": "<subscription-id>",
      "BACKEND_AZURE_RESOURCE_GROUP_NAME": "<resource-group>",
      "BACKEND_AZURE_STORAGE_ACCOUNT_NAME": "<storage-account>",
      "BACKEND_AZURE_STORAGE_ACCOUNT_CONTAINER_NAME": "<container>"
    }
  }
}
```

Add a matching entry for each configured repository. The `apply` environment
uses the same variable names but can have different values.

Environment secret values come from `environment_secret_values` in
`repositories.tfvars.json`. Use the same nested shape, but place test secret
values under the configured secret names:

```json
{
  "alz-mg-policy": {
    "plan": {
      "AZURE_CLIENT_SECRET": "<secret-value>"
    },
    "apply": {
      "AZURE_CLIENT_SECRET": "<secret-value>"
    }
  }
}
```

The example contains fake test secret values only. Never put real credentials
in `repositories.tfvars.json`; use a separate secret-management flow for real
deployments. The workflow validates that every configured variable/secret
name has a non-empty value before Terraform runs. Terraform creates the
environment variables and secrets.

Add a key under `repositories` in the tfvars JSON to create another repo.
Within each repo, `files` maps the destination path to a source file path and,
when needed, `template_variables` supplies values for the source file's
Terraform `templatefile` placeholders.

These are real GitHub Actions workflows; the caller files are placed in
`.github/workflows/`. No Terraform source is copied, so the workflows cannot
successfully validate or deploy until Terraform configuration is added to the
target repository at the configured root module path.

## Run from GitHub

1. Update `workflow_template_repository`, source/template paths, and
   `template_variables` in
   [`repositories.tfvars.json`](./bootstrap/github/repositories.tfvars.json).
   Add any additional target repositories and file mappings there.
2. Add the PAT value as the `ORG_BOOTSTRAP_PAT` Actions secret. Its displayed
   name is only a label. The token must be organization-approved and able to
   create repositories and write contents to both the shared workflow repo
   and target repos. For branch protection, the fine-grained PAT needs
   **Administration: Read and write** for each target repository. A classic
   PAT needs the `repo` scope. If the organization uses SSO, authorize the PAT
   for the organization.
3. Commit and push the config, Terraform root, workflow source files, and
   reusable workflow source files to `main`.
4. Open **Actions → Create repositories and copy GitHub Actions workflow files → Run
   workflow**. Leave `confirm_apply` off to review the plan, then rerun with
   `confirm_apply` enabled to create/update the repos and files.
5. Open **Actions → Create repository environments and values → Run
   workflow**. Leave `confirm_apply` off to review the environment plan, then
   rerun with `confirm_apply` enabled to create/update environments,
   variables, and secrets.

Existing target repositories must use `main` as their default branch. The
workflow imports existing repositories and configured files into temporary
Terraform state before planning, so repeated runs can update them. State is
not persisted between runs.

For apply runs, the repository/file workflow temporarily removes branch
protection, applies repository files, and recreates branch protection
afterward. This bootstrap sequence is required because the required `CI`
status check cannot exist until the CI workflow file has been committed.
Environments, variables, and secrets are managed separately by the
environment workflow.
