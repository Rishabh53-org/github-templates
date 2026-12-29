variable "github_owner" {
  description = "GitHub organization that owns the repositories."
  type        = string
  default     = "Rishabh53-org"
}

variable "repositories" {
  description = "Repository map read from ../github/repositories.tfvars.json."
  type        = map(any)
}

variable "environment_variable_values" {
  type    = any
  default = {}
}

variable "environment_secret_values" {
  type      = any
  default   = {}
  sensitive = true
}

variable "workflow_template_repository" {
  type    = string
  default = ""
}

variable "workflow_template_files" {
  type    = any
  default = {}
}
