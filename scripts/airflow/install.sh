
#!/usr/bin/env bash

# ============================================================
# Connector - Apache Airflow Installation
# Platform : Ubuntu 24.04 LTS
# Runtime  : Docker Engine + Docker Compose
# Airflow  : 3.4.1
# Executor : LocalExecutor
# Database : PostgreSQL 16
# ============================================================

set -Eeuo pipefail

# ----------------------------
# Configuration
# ----------------------------

AIRFLOW_HOME="/opt/airflow"
AIRFLOW_VERSION="3.4.1"
AIRFLOW_IMAGE="apache/airflow:${AIRFLOW_VERSION}"
POSTGRES_IMAGE="postgres:16"
AIRFLOW_UID="50000"

# ----------------------------
# Logging
# ----------------------------

log() {
    echo
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

error_exit() {
    echo
    echo "[ERROR] $*" >&2
    exit 1
}

# ----------------------------
# Root check
# ----------------------------

if [[ "${EUID}" -ne 0 ]]; then
    error_exit "Run this script using sudo: sudo bash install.sh"
fi

# Determine the original SSH user when invoked through sudo.
APP_USER="${SUDO_USER:-}"

if [[ -z "${APP_USER}" || "${APP_USER}" == "root" ]]; then
    APP_USER="root"
fi

if ! id "${APP_USER}" >/dev/null 2>&1; then
    error_exit "Unable to identify application user: ${APP_USER}"
fi

# ----------------------------
# OS validation
# ----------------------------

source /etc/os-release

if [[ "${ID}" != "ubuntu" || "${VERSION_ID}" != "24.04" ]]; then
    error_exit "This installation script currently supports Ubuntu 24.04 only."
fi

log "Operating system: ${PRETTY_NAME}"
log "Application user: ${APP_USER}"

# ----------------------------
# Install prerequisites
# ----------------------------

log "Installing prerequisite packages"

apt-get update

apt-get install -y \
    ca-certificates \
    curl \
    gnupg \
    git \
    jq \
    unzip \
    openssl \
    python3 \
    vim \
    htop

# ----------------------------
# Install Docker Engine
# ----------------------------

if ! command -v docker >/dev/null 2>&1; then

    log "Installing Docker Engine"

    install -m 0755 -d /etc/apt/keyrings

    curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
        -o /etc/apt/keyrings/docker.asc

    chmod a+r /etc/apt/keyrings/docker.asc

    ARCH="$(dpkg --print-architecture)"
    CODENAME="${UBUNTU_CODENAME:-$VERSION_CODENAME}"

    echo \
      "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${CODENAME} stable" \
      > /etc/apt/sources.list.d/docker.list

    apt-get update

    apt-get install -y \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin

else
    log "Docker Engine is already installed"
fi

# ----------------------------
# Start Docker
# ----------------------------

log "Enabling Docker service"

systemctl enable --now docker

docker version
docker compose version

# ----------------------------
# Create Airflow directories
# ----------------------------

log "Creating Airflow directories"

mkdir -p "${AIRFLOW_HOME}"/{dags,logs,plugins,config}

# The Airflow container runs as UID 50000,
# group 0. The host user owns the directories.
# Setgid ensures newly created files inherit
# the root group for container write access.

chown -R "${APP_USER}:root" "${AIRFLOW_HOME}"/{dags,logs,plugins,config}

chmod 2775 "${AIRFLOW_HOME}"/{dags,logs,plugins,config}

cd "${AIRFLOW_HOME}"

# ----------------------------
# Generate Airflow environment
# ----------------------------

log "Preparing Airflow environment"

ENV_FILE="${AIRFLOW_HOME}/.env"

if [[ ! -f "${ENV_FILE}" ]]; then

    log "Generating new Airflow credentials"

    FERNET_KEY="$(openssl rand -base64 32 | tr '/+' '_-')"
    API_SECRET="$(openssl rand -hex 32)"
    DB_PASSWORD="$(openssl rand -hex 32)"

    cat > "${ENV_FILE}" <<EOF
AIRFLOW_UID=${AIRFLOW_UID}
AIRFLOW_IMAGE_NAME=${AIRFLOW_IMAGE}
AIRFLOW_FERNET_KEY=${FERNET_KEY}
AIRFLOW_API_SECRET_KEY=${API_SECRET}
POSTGRES_USER=airflow
POSTGRES_PASSWORD=${DB_PASSWORD}
POSTGRES_DB=airflow
EOF

    chmod 600 "${ENV_FILE}"

else

    log "Existing .env found. Preserving existing credentials."

    if ! grep -q '^AIRFLOW_UID=' "${ENV_FILE}"; then
        echo "AIRFLOW_UID=${AIRFLOW_UID}" >> "${ENV_FILE}"
    fi

    if ! grep -q '^AIRFLOW_IMAGE_NAME=' "${ENV_FILE}"; then
        echo "AIRFLOW_IMAGE_NAME=${AIRFLOW_IMAGE}" >> "${ENV_FILE}"
    fi

    chmod 600 "${ENV_FILE}"

fi

# Ensure the required UID is configured.
if grep -q '^AIRFLOW_UID=' "${ENV_FILE}"; then
    sed -i "s/^AIRFLOW_UID=.*/AIRFLOW_UID=${AIRFLOW_UID}/" "${ENV_FILE}"
fi

# Check mandatory secrets.
for KEY in \
    AIRFLOW_FERNET_KEY \
    AIRFLOW_API_SECRET_KEY \
    POSTGRES_USER \
    POSTGRES_PASSWORD \
    POSTGRES_DB
do
    if ! grep -q "^${KEY}=.\+" "${ENV_FILE}"; then
        error_exit "Missing required environment variable: ${KEY}. Review ${ENV_FILE}."
    fi
done

# ----------------------------
# Generate Docker Compose
# ----------------------------

log "Creating Docker Compose configuration"

cat > "${AIRFLOW_HOME}/docker-compose.yaml" <<'EOF'
x-airflow-common: &airflow-common
  image: ${AIRFLOW_IMAGE_NAME}
  user: "${AIRFLOW_UID}:0"

  environment:
    AIRFLOW__CORE__EXECUTOR: LocalExecutor
    AIRFLOW__CORE__LOAD_EXAMPLES: "false"
    AIRFLOW__CORE__FERNET_KEY: ${AIRFLOW_FERNET_KEY}
    AIRFLOW__DATABASE__SQL_ALCHEMY_CONN: "postgresql+psycopg2://airflow:${POSTGRES_PASSWORD}@postgres/airflow"
    AIRFLOW__API__SECRET_KEY: ${AIRFLOW_API_SECRET_KEY}

  volumes:
    - ./dags:/opt/airflow/dags
    - ./logs:/opt/airflow/logs
    - ./plugins:/opt/airflow/plugins
    - ./config:/opt/airflow/config

  depends_on:
    postgres:
      condition: service_healthy

  restart: unless-stopped

services:

  postgres:
    image: ${POSTGRES_IMAGE:-postgres:16}

    environment:
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}

    volumes:
      - postgres-db-volume:/var/lib/postgresql/data

    healthcheck:
      test: ["CMD", "pg_isready", "-U", "airflow"]
      interval: 10s
      retries: 5
      start_period: 5s

    restart: unless-stopped

  airflow-init:
    <<: *airflow-common

    entrypoint: /bin/bash

    command:
      - -c
      - airflow db migrate

    restart: "no"

  airflow-api-server:
    <<: *airflow-common

    command: api-server

    ports:
      - "8080:8080"

  airflow-scheduler:
    <<: *airflow-common

    command: scheduler

  airflow-dag-processor:
    <<: *airflow-common

    command: dag-processor

  airflow-triggerer:
    <<: *airflow-common

    command: triggerer

volumes:
  postgres-db-volume:
EOF

# ----------------------------
# Validate configuration
# ----------------------------

log "Validating Docker Compose configuration"

docker compose --env-file "${ENV_FILE}" config --quiet

# ----------------------------
# Initialize Airflow database
# ----------------------------

log "Initializing Airflow metadata database"

docker compose --env-file "${ENV_FILE}" \
    run --rm airflow-init

log "Airflow database initialization completed"

# ----------------------------
# Start Airflow services
# ----------------------------

log "Starting Airflow services"

docker compose --env-file "${ENV_FILE}" \
    up -d --remove-orphans

# ----------------------------
# Wait for API server
# ----------------------------

log "Waiting for Airflow API server"

HEALTH_URL="http://127.0.0.1:8080/api/v2/monitor/health"

HEALTHY=false

for ATTEMPT in $(seq 1 30); do

    if curl -fsS "${HEALTH_URL}" >/dev/null 2>&1; then
        HEALTHY=true
        break
    fi

    sleep 10

done

if [[ "${HEALTHY}" != "true" ]]; then
    docker compose --env-file "${ENV_FILE}" logs --tail=100 airflow-api-server
    error_exit "Airflow API server did not become healthy within 5 minutes."
fi

# ----------------------------
# Final status
# ----------------------------

log "Airflow deployment completed successfully"

docker compose --env-file "${ENV_FILE}" ps

echo
echo "============================================================"
echo " Airflow Installation Summary"
echo "============================================================"
echo " Airflow Version : ${AIRFLOW_VERSION}"
echo " Executor        : LocalExecutor"
echo " Database        : PostgreSQL 16"
echo " Web UI          : http://<VM_PUBLIC_IP>:8080"
echo " Installation    : ${AIRFLOW_HOME}"
echo " DAG Directory   : ${AIRFLOW_HOME}/dags"
echo " Logs Directory  : ${AIRFLOW_HOME}/logs"
echo " Plugins         : ${AIRFLOW_HOME}/plugins"
echo "============================================================"

echo
echo "Admin credentials are generated by Airflow SimpleAuthManager."
echo "Retrieve them privately from the API server logs or generated"
echo "password file. Do not publish these credentials."
echo
echo "Useful commands:"
echo "  cd ${AIRFLOW_HOME}"
echo "  docker compose ps"
echo "  docker compose logs -f airflow-api-server"
echo "  docker compose logs -f airflow-scheduler"
echo "  docker compose down"
echo
echo "IMPORTANT: docker compose down does not remove the database volume."
echo "Never use docker compose down -v unless database deletion is intended."
echo

