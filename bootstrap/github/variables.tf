variable "github_owner" {
  description = "GitHub organization that owns the repositories."
  type        = string
}

variable "repositories" {
  description = "Repositories to create or update, with destination paths mapped to source YAML files."
  type = map(object({
    visibility = optional(string, "private")
    entra_application_name = optional(string, "")
    azure_subscription_id  = optional(string, "")
    branch_protection = optional(object({
      pattern                         = optional(string, "main")
      required_approving_review_count = optional(number, 1)
      dismiss_stale_reviews           = optional(bool, true)
      require_code_owner_reviews      = optional(bool, false)
      require_last_push_approval      = optional(bool, false)
      enforce_admins                  = optional(bool, true)
      require_conversation_resolution = optional(bool, true)
      required_linear_history         = optional(bool, true)
      allows_force_pushes             = optional(bool, false)
      allows_deletions                = optional(bool, false)
      strict_status_checks            = optional(bool, true)
      required_status_checks          = optional(list(string), [])
    }), null)
    environments = optional(map(object({
      variables = optional(list(string), [])
      secrets   = optional(list(string), [])
    })), {})
    files = map(object({
      source             = string
      template_variables = optional(map(string), {})
    }))
  }))

  validation {
    condition     = length(var.repositories) > 0
    error_message = "Define at least one repository in repositories.tfvars.json."
  }

  validation {
    condition     = alltrue([for name in keys(var.repositories) : length(name) <= 100 && can(regex("^[A-Za-z0-9._-]+$", name))])
    error_message = "Repository names must be 1-100 characters and contain only letters, numbers, periods, underscores, or hyphens."
  }

  validation {
    condition     = alltrue([for repository in values(var.repositories) : length(repository.files) > 0])
    error_message = "Each configured repository must contain at least one file."
  }

  validation {
    condition     = alltrue([for repository in values(var.repositories) : contains(["private", "public", "internal"], repository.visibility)])
    error_message = "Repository visibility must be private, public, or internal."
  }

  validation {
    condition = alltrue([
      for repository in values(var.repositories) : alltrue([
        for environment in values(repository.environments) : (
          alltrue([for name in environment.variables : can(regex("^[A-Za-z_][A-Za-z0-9_]*$", name))]) &&
          alltrue([for name in environment.secrets : can(regex("^[A-Za-z_][A-Za-z0-9_]*$", name))])
        )
      ])
    ])
    error_message = "Environment variable and secret names must use GitHub Actions naming rules."
  }

  validation {
    condition = alltrue([
      for repository in values(var.repositories) :
      repository.branch_protection == null ||
      (repository.branch_protection.required_approving_review_count >= 0 &&
      repository.branch_protection.required_approving_review_count <= 6)
    ])
    error_message = "required_approving_review_count must be between 0 and 6."
  }
}

variable "environment_variable_values" {
  description = "Per-repository environment variable values supplied by repositories.tfvars.json."
  type        = map(map(map(string)))
  default     = {}
}

variable "environment_secret_values" {
  description = "Per-repository environment secret values supplied by repositories.tfvars.json."
  type        = map(map(map(string)))
  default     = {}
  sensitive   = true
}

variable "workflow_template_repository" {
  description = "Repository that hosts the shared GitHub Actions reusable workflows."
  type        = string
}

variable "workflow_template_files" {
  description = "Reusable GitHub Actions workflow files to publish to the shared template repository."
  type = map(object({
    source             = string
    template_variables = optional(map(string), {})
  }))

  validation {
    condition     = length(var.workflow_template_files) > 0
    error_message = "Configure at least one reusable workflow file."
  }
}
