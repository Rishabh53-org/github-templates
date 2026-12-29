$ErrorActionPreference = "Stop"

if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
  throw "Azure CLI is not installed or not on PATH."
}

az account show --output none
if ($LASTEXITCODE -ne 0) {
  throw "Azure CLI is not logged in. Run 'az login' and retry."
}

Push-Location $PSScriptRoot
try {
  terraform init -input=false
  terraform plan -input=false -var-file="../github/repositories.tfvars.json" -out=tfplan

  $answer = Read-Host "Apply this plan? Type 'yes' to continue"
  if ($answer -ne "yes") {
    Write-Host "Apply cancelled."
    exit 0
  }

  terraform apply -input=false -auto-approve tfplan
}
finally {
  Pop-Location
}
