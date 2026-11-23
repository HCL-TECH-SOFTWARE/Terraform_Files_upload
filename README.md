# AppScan360 Terraform (Azure + GCP)

This repository provisions infrastructure using  Terraform for:
1. Azure (AKS + Storage + PostgreSQL)
2. GCP (GKE + Cloud SQL + Filestore)

The deployment scripts use a full-stack flow for Azure or GCP cloud stack:
1. terraform init
2. terraform plan (or plan -destroy)
3. optional terraform apply (interactive confirmation)

## Prerequisites

Install these tools before running deployments.

1. Terraform 1.6.6
2. kubectl
3. helm

Verify:

```bash
terraform version
kubectl version --client
helm version
```

### Azure stack

1. Azure CLI
2. Azure login and subscription selection

```bash
az login
az account set --subscription "<subscription-id-or-name>"
az account show --output table
```

### GCP stack

1. gcloud CLI
2. gcloud authentication

```bash
gcloud auth login
gcloud config set project "<gcp-project-id>"
```

## Repository Layout

```text
AS360-Terraform/
├── .gitignore
├── README.md
├── script_for_infra_deploy/
│   ├── deploy_infra.sh
│   └── deploy_infra.ps1
└── stacks/
   ├── azure/
   │   ├── main.tf
   │   ├── variables.tf
   │   ├── terraform.tfvars
   │   ├── modules/
   │   │   ├── aks/
   │   │   ├── sql/
   │   │   └── storage-account/
   │   ├── .terraform-data/          # runtime data dir (default)
   │   ├── terraform-plan/           # generated plan file
   │   └── terraform.tfstate         # local backend state
   └── gcp/
      ├── main.tf
      ├── variables.tf
      ├── terraform.tfvars
      ├── modules/
      │   └── gcp/
      ├── .terraform-data/          # runtime data dir (default)
      ├── terraform-plan/           # generated plan file
      └── terraform.tfstate         # local backend state
```

## Configuration

### Azure

Update the Azure tfvars values at location:- stacks/azure/terraform.tfvars


### GCP

Update the GCP tfvars values at location:- stacks/gcp/terraform.tfvars

Notes:

1. For GCP Cloud SQL SQL Server, set TF_VAR_cloud_sql_root_password and For Azure Database set TF_VAR_database_admin_password in environment.
2. When bootstrap is enabled, exactly one ingress choice should be enabled:
  - enable_istio = true and enable_traefik = false
  - or enable_istio = false and enable_traefik = true

## Deployment Scripts

Scripts:

1. Bash: script_for_infra_deploy/deploy_infra.sh
2. PowerShell: script_for_infra_deploy/deploy_infra.ps1


## Steps to run the infra deployment

### Bash 

```bash
chmod +x ./script_for_infra_deploy/deploy_infra.sh

# Azure
CLOUD_PROVIDER=azure DEPLOY_ACTION=plan ./script_for_infra_deploy/deploy_infra.sh
CLOUD_PROVIDER=azure DEPLOY_ACTION=apply ./script_for_infra_deploy/deploy_infra.sh
CLOUD_PROVIDER=azure DEPLOY_ACTION=destroy ./script_for_infra_deploy/deploy_infra.sh

# GCP
CLOUD_PROVIDER=gcp DEPLOY_ACTION=plan ./script_for_infra_deploy/deploy_infra.sh
CLOUD_PROVIDER=gcp DEPLOY_ACTION=apply ./script_for_infra_deploy/deploy_infra.sh
CLOUD_PROVIDER=gcp DEPLOY_ACTION=destroy ./script_for_infra_deploy/deploy_infra.sh
```

Optional custom paths:

```bash
export TF_DATA_DIR="$(pwd)/stacks/.terraform-data/azure"
export TFVARS_FILE="terraform.tfvars"
CLOUD_PROVIDER=azure DEPLOY_ACTION=apply ./script_for_infra_deploy/deploy_infra.sh
```

### PowerShell

```powershell
# Azure
$env:CLOUD_PROVIDER = "azure"
$env:DEPLOY_ACTION = "plan"
.\script_for_infra_deploy\deploy_infra.ps1

$env:DEPLOY_ACTION = "apply"
.\script_for_infra_deploy\deploy_infra.ps1

$env:DEPLOY_ACTION = "destroy"
.\script_for_infra_deploy\deploy_infra.ps1

# GCP
$env:CLOUD_PROVIDER = "gcp"
$env:DEPLOY_ACTION = "plan"
.\script_for_infra_deploy\deploy_infra.ps1

$env:DEPLOY_ACTION = "apply"
.\script_for_infra_deploy\deploy_infra.ps1

$env:DEPLOY_ACTION = "destroy"
.\script_for_infra_deploy\deploy_infra.ps1
```

Optional custom paths:

```powershell
$env:TF_DATA_DIR = "C:\path\to\AS360-terraform\stacks\.terraform-data\azure"
$env:TFVARS_FILE = "terraform.tfvars"
$env:CLOUD_PROVIDER = "azure"
$env:DEPLOY_ACTION = "apply"
.\script_for_infra_deploy\deploy_infra.ps1
```

## Validation and Outputs

After apply:

```bash
terraform -chdir=stacks/azure output
terraform -chdir=stacks/gcp output
```

For plan review:

```bash
terraform -chdir=stacks/azure show terraform-plan/terraform.tfplan
terraform -chdir=stacks/gcp show terraform-plan/terraform.tfplan
```

## Security Notes

1. Avoid storing secrets directly in terraform.tfvars.
2. Prefer environment variables for sensitive values (for example TF_VAR_database_admin_password, TF_VAR_cloud_sql_root_password).
3. Do not commit state files, plan files, kubeconfig, or runtime directories.
