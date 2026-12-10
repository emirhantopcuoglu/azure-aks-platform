#!/usr/bin/env bash
# Lets GitHub Actions sign in to Azure through OIDC federation, so no client secret exists.
# Two identities keep pull request runs read-only:
#   plan:  reads Azure and the state files; trusted for pull_request runs
#   apply: changes Azure and writes state; trusted only for jobs in the "dev" environment,
#          which wait for a manual approval
# Requires an authenticated Azure CLI (az login) and GitHub CLI (gh auth login).
set -euo pipefail

GITHUB_REPOSITORY="${GITHUB_REPOSITORY:-emirhantopcuoglu/azure-aks-platform}"
STATE_RESOURCE_GROUP="${STATE_RESOURCE_GROUP:-rg-tfstate}"
STATE_STORAGE_ACCOUNT="${STATE_STORAGE_ACCOUNT:-sttfstateac92e6ef}"
STATE_CONTAINER="${STATE_CONTAINER:-tfstate}"
PLAN_APP_NAME="sp-aks-platform-gha-plan"
APPLY_APP_NAME="sp-aks-platform-gha-apply"
APPLY_ENVIRONMENT="dev"
GITHUB_OIDC_ISSUER="https://token.actions.githubusercontent.com"
AZURE_TOKEN_EXCHANGE_AUDIENCE="api://AzureADTokenExchange"
# Network Contributor is the only role Terraform assigns (the AKS identity on its subnet)
NETWORK_CONTRIBUTOR_ROLE_ID="4d97b98b-1d4f-4787-a291-c67834d212e7"

# MSYS_NO_PATHCONV stops Git Bash rewriting "/subscriptions/..." scopes (no-op on Linux)
export MSYS_NO_PATHCONV=1

# Prints the app ID; creates the app registration and its service principal if missing
ensure_service_principal() {
  local app_name="$1" app_id
  app_id="$(az ad app list --display-name "${app_name}" --query "[0].appId" --output tsv)"
  if [[ -z "${app_id}" ]]; then
    echo "Creating app registration '${app_name}'..." >&2
    app_id="$(az ad app create --display-name "${app_name}" --query appId --output tsv)"
  fi
  if [[ -z "$(az ad sp list --filter "appId eq '${app_id}'" --query "[0].id" --output tsv)" ]]; then
    az ad sp create --id "${app_id}" --output none
  fi
  echo "${app_id}"
}

# Extra arguments are passed through, e.g. a role assignment condition
assign_role() {
  local app_id="$1" role="$2" scope="$3"
  shift 3
  local object_id
  object_id="$(az ad sp list --filter "appId eq '${app_id}'" --query "[0].id" --output tsv)"
  echo "Granting '${role}' on ${scope##*/}..." >&2
  # Passing the object ID and principal type avoids waiting for directory replication
  az role assignment create --assignee-object-id "${object_id}" \
    --assignee-principal-type ServicePrincipal --role "${role}" --scope "${scope}" "$@" --output none
}

ensure_federated_credential() {
  local app_id="$1" name="$2" subject="$3" parameters
  parameters="{\"name\": \"${name}\", \"issuer\": \"${GITHUB_OIDC_ISSUER}\", \"subject\": \"${subject}\", \"audiences\": [\"${AZURE_TOKEN_EXCHANGE_AUDIENCE}\"]}"
  echo "Trusting GitHub tokens with subject '${subject}'..." >&2
  if az ad app federated-credential show --id "${app_id}" --federated-credential-id "${name}" --output none 2>/dev/null; then
    az ad app federated-credential update --id "${app_id}" --federated-credential-id "${name}" --parameters "${parameters}" --output none
  else
    az ad app federated-credential create --id "${app_id}" --parameters "${parameters}" --output none
  fi
}

# Jobs in this environment wait for the repository owner's approval and run only from main
ensure_github_environment() {
  local reviewer_id
  reviewer_id="$(gh api "repos/${GITHUB_REPOSITORY}" --jq .owner.id)"
  echo "Configuring GitHub environment '${APPLY_ENVIRONMENT}'..." >&2
  gh api --method PUT "repos/${GITHUB_REPOSITORY}/environments/${APPLY_ENVIRONMENT}" --silent --input - <<EOF
{"reviewers": [{"type": "User", "id": ${reviewer_id}}],
 "deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
EOF
  if ! gh api "repos/${GITHUB_REPOSITORY}/environments/${APPLY_ENVIRONMENT}/deployment-branch-policies" \
    --jq '.branch_policies[].name' | grep -qx main; then
    gh api --method POST "repos/${GITHUB_REPOSITORY}/environments/${APPLY_ENVIRONMENT}/deployment-branch-policies" \
      -f name=main -f type=branch --silent
  fi
}

SUBSCRIPTION_SCOPE="/subscriptions/$(az account show --query id --output tsv)"
STORAGE_ID="$(az storage account show --name "${STATE_STORAGE_ACCOUNT}" --resource-group "${STATE_RESOURCE_GROUP}" --query id --output tsv)"
STATE_CONTAINER_SCOPE="${STORAGE_ID}/blobServices/default/containers/${STATE_CONTAINER}"
# Ask GitHub for the exact subject prefix: this repository uses immutable subjects that embed
# owner and repository IDs, so a re-created repository with the same name gets no access
SUBJECT_PREFIX="$(gh api "repos/${GITHUB_REPOSITORY}/actions/oidc/customization/sub" --jq .sub_claim_prefix)"

# Pull request plans run without a state lock, so reading the state is enough
PLAN_APP_ID="$(ensure_service_principal "${PLAN_APP_NAME}")"
assign_role "${PLAN_APP_ID}" "Reader" "${SUBSCRIPTION_SCOPE}"
assign_role "${PLAN_APP_ID}" "Storage Blob Data Reader" "${STATE_CONTAINER_SCOPE}"
ensure_federated_credential "${PLAN_APP_ID}" "github-pull-request" "${SUBJECT_PREFIX}:pull_request"

# The condition limits role assignment rights to granting or removing Network Contributor
ROLE_ASSIGNMENT_CONDITION="((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR (@Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {${NETWORK_CONTRIBUTOR_ROLE_ID}})) AND ((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR (@Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {${NETWORK_CONTRIBUTOR_ROLE_ID}}))"
APPLY_APP_ID="$(ensure_service_principal "${APPLY_APP_NAME}")"
assign_role "${APPLY_APP_ID}" "Contributor" "${SUBSCRIPTION_SCOPE}"
assign_role "${APPLY_APP_ID}" "Role Based Access Control Administrator" "${SUBSCRIPTION_SCOPE}" \
  --condition "${ROLE_ASSIGNMENT_CONDITION}" --condition-version "2.0"
assign_role "${APPLY_APP_ID}" "Storage Blob Data Contributor" "${STATE_CONTAINER_SCOPE}"
ensure_federated_credential "${APPLY_APP_ID}" "github-environment-${APPLY_ENVIRONMENT}" "${SUBJECT_PREFIX}:environment:${APPLY_ENVIRONMENT}"

ensure_github_environment

# Values are piped to gh, so they never appear in the terminal
echo "Storing identifiers as GitHub secrets (they identify, they do not authenticate)..." >&2
az account show --query tenantId --output tsv | gh secret set AZURE_TENANT_ID --repo "${GITHUB_REPOSITORY}"
az account show --query id --output tsv | gh secret set AZURE_SUBSCRIPTION_ID --repo "${GITHUB_REPOSITORY}"
echo "${PLAN_APP_ID}" | gh secret set AZURE_PLAN_CLIENT_ID --repo "${GITHUB_REPOSITORY}"
echo "${APPLY_APP_ID}" | gh secret set AZURE_APPLY_CLIENT_ID --repo "${GITHUB_REPOSITORY}"

echo "Done." >&2
