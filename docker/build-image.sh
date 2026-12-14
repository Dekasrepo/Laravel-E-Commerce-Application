#!/usr/bin/env bash
set -euo pipefail

# Non-sensitive image and application configuration.
IMAGE_NAME="shopwise"
IMAGE_TAG="latest"
GITHUB_USERNAME="Dekasrepo"
REPOSITORY_NAME="multi-tier-app-code"
APPLICATION_CODE_FILE_NAME="shopwise"
RDS_ENDPOINT="dev-nest-db.cz8imamwshze.eu-west-3.rds.amazonaws.com"
RDS_DB_NAME="applicationdb"
RDS_DB_USERNAME="admin"
DOMAIN_NAME="www.jideka.com.ng"
SECRET_NAME="dev-nest-secrets"
AWS_REGION="eu-west-3"

GREEN='\033[0;32m'
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${CYAN}Starting Docker build for ${IMAGE_NAME}...\nRetrieving the GitHub build token from Secrets Manager...\n${NC}"

SECRET_JSON="$(aws secretsmanager get-secret-value \
  --secret-id "${SECRET_NAME}" \
  --region "${AWS_REGION}" \
  --query SecretString \
  --output text)"

PERSONAL_ACCESS_TOKEN="$(printf '%s' "${SECRET_JSON}" | jq -er '.personal_access_token')"
if [[ -z "${PERSONAL_ACCESS_TOKEN}" || "${PERSONAL_ACCESS_TOKEN}" == "null" ]]; then
  echo -e "${RED}The personal_access_token value is missing from the Secrets Manager secret.${NC}" >&2
  exit 1
fi

export DOCKER_BUILDKIT=1
export PERSONAL_ACCESS_TOKEN_SECRET="${PERSONAL_ACCESS_TOKEN}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Only the source-repository token is passed as a BuildKit secret.
# The database password is deliberately retrieved by the running pod,
# not supplied during image construction.
docker build \
  --secret id=personal_access_token,env=PERSONAL_ACCESS_TOKEN_SECRET \
  --build-arg GITHUB_USERNAME="${GITHUB_USERNAME}" \
  --build-arg REPOSITORY_NAME="${REPOSITORY_NAME}" \
  --build-arg APPLICATION_CODE_FILE_NAME="${APPLICATION_CODE_FILE_NAME}" \
  --build-arg RDS_ENDPOINT="${RDS_ENDPOINT}" \
  --build-arg RDS_DB_NAME="${RDS_DB_NAME}" \
  --build-arg RDS_DB_USERNAME="${RDS_DB_USERNAME}" \
  --build-arg DOMAIN_NAME="${DOMAIN_NAME}" \
  -t "${IMAGE_NAME}:${IMAGE_TAG}" \
  -f "${SCRIPT_DIR}/Dockerfile" \
  "${SCRIPT_DIR}"

unset PERSONAL_ACCESS_TOKEN_SECRET PERSONAL_ACCESS_TOKEN SECRET_JSON

echo -e "${GREEN}Docker image ${IMAGE_NAME}:${IMAGE_TAG} built successfully.${NC}"
