locals {
  branch_protection_configs = {
    for repository_name, repository in var.repositories :
    repository_name => repository.branch_protection
    if repository.branch_protection != null
  }

  environment_configs = merge([
    for repository_name, repository in var.repositories : {
      for environment_name, environment in repository.environments :
      "${repository_name}::${environment_name}" => {
        repository  = repository_name
        environment = environment_name
        variables   = environment.variables
        secrets     = environment.secrets
      }
    }
  ]...)

  environment_variable_configs = merge([
    for key, environment in local.environment_configs : {
      for variable_name in environment.variables :
      "${key}::${variable_name}" => {
        repository    = environment.repository
        environment   = environment.environment
        variable_name = variable_name
        value         = var.environment_variable_values[environment.repository][environment.environment][variable_name]
      }
    }
  ]...)

  environment_secret_configs = merge([
    for key, environment in local.environment_configs : {
      for secret_name in environment.secrets :
      "${key}::${secret_name}" => {
        repository  = environment.repository
        environment = environment.environment
        secret_name = secret_name
        value       = var.environment_secret_values[environment.repository][environment.environment][secret_name]
      }
    }
  ]...)

  shared_workflow_files = {
    for destination_path, file_definition in var.workflow_template_files :
    destination_path => templatefile(
      "${path.module}/../../${file_definition.source}",
      file_definition.template_variables
    )
  }

  pipeline_files = merge([
    for repository_name, repository in var.repositories : {
      for destination_path, file_definition in repository.files :
      "${repository_name}::${destination_path}" => {
        repository = repository_name
        path       = destination_path
        content    = templatefile("${path.module}/../../${file_definition.source}", file_definition.template_variables)
      }
    }
  ]...)
}

resource "github_repository" "target" {
  for_each = var.repositories

  name                   = each.key
  description            = each.key
  visibility             = each.value.visibility
  auto_init              = true
  has_issues             = true
  delete_branch_on_merge = true
}

resource "github_repository_file" "pipeline_files" {
  for_each = local.pipeline_files

  repository          = github_repository.target[each.value.repository].name
  branch              = "main"
  file                = each.value.path
  content             = each.value.content
  commit_message      = "Add ${each.value.path} [skip ci]"
  overwrite_on_create = true
}

resource "github_branch_protection" "target" {
  for_each = local.branch_protection_configs

  repository_id                   = github_repository.target[each.key].name
  pattern                         = each.value.pattern
  enforce_admins                  = each.value.enforce_admins
  require_conversation_resolution = each.value.require_conversation_resolution
  required_linear_history         = each.value.required_linear_history
  allows_force_pushes             = each.value.allows_force_pushes
  allows_deletions                = each.value.allows_deletions

  dynamic "required_status_checks" {
    for_each = length(each.value.required_status_checks) > 0 ? [1] : []
    content {
      strict   = each.value.strict_status_checks
      contexts = each.value.required_status_checks
    }
  }

  required_pull_request_reviews {
    dismiss_stale_reviews           = each.value.dismiss_stale_reviews
    require_code_owner_reviews      = each.value.require_code_owner_reviews
    required_approving_review_count = each.value.required_approving_review_count
    require_last_push_approval      = each.value.require_last_push_approval
  }
}

resource "github_repository_environment" "target" {
  for_each = local.environment_configs

  repository          = github_repository.target[each.value.repository].name
  environment         = each.value.environment
  can_admins_bypass   = false
  prevent_self_review = true

  deployment_branch_policy {
    protected_branches     = true
    custom_branch_policies = false
  }
}

resource "github_actions_environment_variable" "target" {
  for_each = local.environment_variable_configs

  repository    = github_repository.target[each.value.repository].name
  environment   = github_repository_environment.target["${each.value.repository}::${each.value.environment}"].environment
  variable_name = each.value.variable_name
  value         = each.value.value
}

resource "github_actions_environment_secret" "target" {
  for_each = local.environment_secret_configs

  repository  = github_repository.target[each.value.repository].name
  environment = github_repository_environment.target["${each.value.repository}::${each.value.environment}"].environment
  secret_name = each.value.secret_name
  value       = each.value.value
}

resource "github_repository_file" "shared_workflows" {
  for_each = local.shared_workflow_files

  repository          = var.workflow_template_repository
  branch              = "main"
  file                = each.key
  content             = each.value
  commit_message      = "Add reusable GitHub Actions workflow [skip ci]"
  overwrite_on_create = true
}
