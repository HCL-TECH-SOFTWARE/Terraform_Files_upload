# Copyright 2026 HCL America, Inc.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
echo "ROOT_DIR=$ROOT_DIR"

CLOUD_PROVIDER="${CLOUD_PROVIDER:-azure}"
STACK_DIR="$ROOT_DIR/stacks/$CLOUD_PROVIDER"

if [ -f "$STACK_DIR/main.tf" ]; then
  echo "Using stack: $CLOUD_PROVIDER"
  cd "$STACK_DIR"
else
  echo "WARNING: stack '$CLOUD_PROVIDER' not found. Falling back to root configuration."
  cd "$ROOT_DIR"
fi

# Allow overriding Terraform working data directory (for .terraform and related files)
if [ -z "${TF_DATA_DIR:-}" ]; then
  export TF_DATA_DIR="$PWD/.terraform-data"
fi
mkdir -p "$TF_DATA_DIR"
echo "Using TF_DATA_DIR: $TF_DATA_DIR"

echo "Initializing Terraform..."
terraform init

TFVARS_FILE="${TFVARS_FILE:-terraform.tfvars}"
DEPLOY_ACTION="${DEPLOY_ACTION:-apply}"
PLAN_DIR="$PWD/terraform-plan"
PLAN_FILE="$PLAN_DIR/terraform.tfplan"

DEPLOY_ACTION="$(echo "$DEPLOY_ACTION" | tr '[:upper:]' '[:lower:]')"

if [ "$DEPLOY_ACTION" != "apply" ] && [ "$DEPLOY_ACTION" != "destroy" ] && [ "$DEPLOY_ACTION" != "plan" ]; then
  echo "ERROR: DEPLOY_ACTION must be 'apply', 'destroy', or 'plan'."
  exit 1
fi

mkdir -p "$PLAN_DIR"

echo "Formatting Terraform files..."
terraform fmt -recursive

if [ "$#" -gt 0 ]; then
  echo "INFO: Module arguments are ignored. Running a single full-stack plan/apply flow."
fi

if [ "$CLOUD_PROVIDER" = "azure" ]; then
  default_kube="$PWD/kubeconfig"
  selected_kube="${TF_VAR_kubeconfig_path:-${KUBECONFIG:-$default_kube}}"

  if [ ! -s "$selected_kube" ]; then
    c_name=$(grep -E '^\s*cluster_name\s*=' "$TFVARS_FILE" 2>/dev/null | head -n1 | cut -d'=' -f2 | tr -d ' "' || true)
    r_name=$(grep -E '^\s*resource_group_name\s*=' "$TFVARS_FILE" 2>/dev/null | head -n1 | cut -d'=' -f2 | tr -d ' "' || true)
    if [ -n "$c_name" ] && [ -n "$r_name" ]; then
      az aks get-credentials --resource-group "$r_name" --name "$c_name" --file "$selected_kube" --overwrite-existing 2>/dev/null || true
    fi
  fi

  echo ""
  echo "--------------------------------------------------------------------------------"
  echo " Kubeconfig Configuration"
  echo "--------------------------------------------------------------------------------"
  read -r -p "Enter path to kubeconfig file [press Enter to use: '$selected_kube']: " user_kube_input
  if [ -n "$user_kube_input" ]; then
    selected_kube="$user_kube_input"
  fi

  if [[ "$selected_kube" != /* ]]; then
    selected_kube="$PWD/$selected_kube"
  fi

  if [ -s "$selected_kube" ]; then
    echo "Using kubeconfig: $selected_kube"
    export KUBECONFIG="$selected_kube"
    export TF_VAR_kubeconfig_path="$selected_kube"
    chmod 600 "$selected_kube" 2>/dev/null || true
  else
    echo "Notice: kubeconfig not present yet; if creating AKS for the first time, it will be generated during apply."
  fi
fi

echo ""
echo "================================================================================"
echo " Planning: Full Stack"
echo "================================================================================"

if [ "$DEPLOY_ACTION" = "destroy" ]; then
  terraform plan -destroy -var-file="$TFVARS_FILE" -out="$PLAN_FILE"
else
  terraform plan -var-file="$TFVARS_FILE" -out="$PLAN_FILE"
fi

echo ""
echo "--------------------------------------------------------------------------------"
echo " Plan generated for: Full Stack"
echo " Plan file saved at: $PLAN_FILE"
echo "--------------------------------------------------------------------------------"

if [ "$DEPLOY_ACTION" = "plan" ]; then
  echo "PLAN mode selected. Skipping apply."
  echo ""
  echo "================================================================================"
  echo " Terraform run completed successfully with action: $DEPLOY_ACTION"
  echo " Deployment workflow completed."
  echo "================================================================================"
  exit 0
fi

while true; do
  echo "--------------------------------------------------------------------------------"
  read -r -p "Have you reviewed the full-stack plan and confirm you want to proceed with action: $DEPLOY_ACTION? (y/yes to apply, s/skip to skip, n/no to abort): " user_input
  echo "--------------------------------------------------------------------------------"
  case "$user_input" in
    [yY]|[yY][eE][sS])
      echo "Applying full-stack plan with action: $DEPLOY_ACTION..."
      terraform apply "$PLAN_FILE"
      echo "Successfully completed: Full Stack"
      break
      ;;
    [sS]|[sS][kK][iI][pP])
      echo "Skipping apply."
      break
      ;;
    [nN]|[nN][oO])
      echo "Deployment aborted by user."
      exit 1
      ;;
    *)
      echo "Invalid choice. Please enter 'y' (yes), 's' (skip), or 'n' (no/abort)."
      ;;
  esac
done

echo ""
echo "================================================================================"
echo " Terraform run completed successfully with action: $DEPLOY_ACTION"
echo " Deployment workflow completed."
echo "================================================================================"
