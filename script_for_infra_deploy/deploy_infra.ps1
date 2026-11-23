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

param(
  [string[]]$Modules,
  [string]$TfvarsFile = $env:TFVARS_FILE,
  [string]$CloudProvider = $env:CLOUD_PROVIDER,
  [ValidateSet('apply', 'destroy', 'plan')]
  [string]$DeployAction = $env:DEPLOY_ACTION
)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RootDir = Join-Path $ScriptDir '..'
if (-not $CloudProvider) { $CloudProvider = 'azure' }
if (-not $DeployAction) { $DeployAction = 'apply' }
$DeployAction = $DeployAction.ToLower()

$StackDir = Join-Path $RootDir (Join-Path 'stacks' $CloudProvider)
if (Test-Path (Join-Path $StackDir 'main.tf')) {
  Write-Host "Using stack: $CloudProvider"
  Set-Location -Path $StackDir
} else {
  Write-Host "WARNING: stack '$CloudProvider' not found. Falling back to root configuration."
  Set-Location -Path $RootDir
}

# Allow overriding Terraform working data directory (for .terraform and related files)
if (-not $env:TF_DATA_DIR) {
  $env:TF_DATA_DIR = Join-Path $PWD '.terraform-data'
}
if (-not (Test-Path $env:TF_DATA_DIR)) {
  New-Item -ItemType Directory -Path $env:TF_DATA_DIR | Out-Null
}
Write-Host "Using TF_DATA_DIR: $env:TF_DATA_DIR"

Write-Host 'Initializing Terraform...'
terraform init

if (-not $TfvarsFile) { $TfvarsFile = 'terraform.tfvars' }

$PlanDir = Join-Path $PWD 'terraform-plan'
if (-not (Test-Path $PlanDir)) {
  New-Item -ItemType Directory -Path $PlanDir | Out-Null
}
$PlanFile = Join-Path $PlanDir 'terraform.tfplan'

Write-Host 'Formatting Terraform files...'
terraform fmt -recursive

if ($Modules -and $Modules.Count -gt 0) {
  Write-Host 'INFO: Module arguments are ignored. Running a single full-stack plan/apply flow.'
}

if ($CloudProvider -eq 'azure') {
  $defaultKube = Join-Path $PWD 'kubeconfig'
  $selectedKube = if ($env:TF_VAR_kubeconfig_path) { $env:TF_VAR_kubeconfig_path } elseif ($env:KUBECONFIG) { $env:KUBECONFIG } else { $defaultKube }

  if (-not (Test-Path $selectedKube) -or (Get-Item $selectedKube).Length -eq 0) {
    $cMatch = Select-String -Path $TfvarsFile -Pattern '^\s*cluster_name\s*=\s*"([^"]+)"'
    $rMatch = Select-String -Path $TfvarsFile -Pattern '^\s*resource_group_name\s*=\s*"([^"]+)"'
    if ($cMatch -and $rMatch) {
      $cName = $cMatch.Matches.Groups[1].Value
      $rName = $rMatch.Matches.Groups[1].Value
      az aks get-credentials --resource-group $rName --name $cName --file $selectedKube --overwrite-existing 2>$null
    }
  }

  Write-Host ''
  Write-Host '--------------------------------------------------------------------------------'
  Write-Host ' Kubeconfig Configuration'
  Write-Host '--------------------------------------------------------------------------------'
  $userKubeInput = Read-Host "Enter path to kubeconfig file [press Enter to use: '$selectedKube']"
  if ($userKubeInput -and $userKubeInput.Trim() -ne '') {
    $selectedKube = $userKubeInput.Trim()
  }

  if (-not [System.IO.Path]::IsPathRooted($selectedKube)) {
    $selectedKube = Join-Path $PWD $selectedKube
  }

  if (Test-Path $selectedKube) {
    Write-Host "Using kubeconfig: $selectedKube"
    $env:KUBECONFIG = $selectedKube
    $env:TF_VAR_kubeconfig_path = $selectedKube
  } else {
    Write-Host 'Notice: kubeconfig not present yet; if creating AKS for the first time, it will be generated during apply.'
  }
}

Write-Host ''
Write-Host '================================================================================'
Write-Host ' Planning: Full Stack'
Write-Host '================================================================================'

if ($DeployAction -eq 'destroy') {
  terraform plan -destroy -var-file=$TfvarsFile -out=$PlanFile
} else {
  terraform plan -var-file=$TfvarsFile -out=$PlanFile
}

Write-Host ''
Write-Host '--------------------------------------------------------------------------------'
Write-Host ' Plan generated for: Full Stack'
Write-Host " Plan file saved at: $PlanFile"
Write-Host '--------------------------------------------------------------------------------'

if ($DeployAction -eq 'plan') {
  Write-Host 'PLAN mode selected. Skipping apply.'
  Write-Host ''
  Write-Host '================================================================================'
  Write-Host " Terraform run completed successfully with action: $DeployAction"
  Write-Host ' Deployment workflow completed.'
  Write-Host '================================================================================'
  exit 0
}

while ($true) {
  Write-Host '================================================================================'
  Write-Host '--------------------------------------------------------------------------------'
  $userInput = Read-Host "Have you reviewed the full-stack plan and confirm you want to proceed with action: $DeployAction? (y/yes to apply, s/skip to skip, n/no to abort)"
  Write-Host '--------------------------------------------------------------------------------'
  Write-Host '================================================================================'
  $answer = $userInput.Trim().ToLower()

  if ($answer -eq 'y' -or $answer -eq 'yes') {
    Write-Host "Applying full-stack plan with action: $DeployAction..."
    terraform apply $PlanFile
    Write-Host 'Successfully completed: Full Stack'
    break
  }
  elseif ($answer -eq 's' -or $answer -eq 'skip') {
    Write-Host 'Skipping apply.'
    break
  }
  elseif ($answer -eq 'n' -or $answer -eq 'no') {
    Write-Host 'Deployment aborted by user.'
    exit 1
  }
  else {
    Write-Host "Invalid choice. Please enter 'y' (yes), 's' (skip), or 'n' (no/abort)."
  }
}

Write-Host ''
Write-Host '================================================================================'
Write-Host " Terraform run completed successfully with action: $DeployAction"
Write-Host ' Deployment workflow completed.'
Write-Host '================================================================================'
