#!/usr/bin/env bash
set -euo pipefail

SECRET_FILE="${SECRETS_FILE:-/mnt/secrets-store/dev-nest-eks-secrets}"

if [[ ! -r "${SECRET_FILE}" ]]; then
  echo "ERROR: Secrets Manager mount is missing or unreadable: ${SECRET_FILE}" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required to read the mounted Secrets Manager JSON." >&2
  exit 1
fi

DB_PASSWORD="$(jq -er '.password' "${SECRET_FILE}")"
if [[ -z "${DB_PASSWORD}" || "${DB_PASSWORD}" == "null" ]]; then
  echo "ERROR: The mounted secret does not contain a non-empty 'password' field." >&2
  exit 1
fi

# Export at runtime. The Docker image contains no database password.
export DB_PASSWORD

# Start PHP-FPM with the exported environment, then keep Apache in the
# foreground so the container lifecycle follows the web server process.
php-fpm
exec httpd -D FOREGROUND
