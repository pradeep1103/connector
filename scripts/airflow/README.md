# Apache Airflow Deployment

## Environment

- Ubuntu 24.04 LTS
- Docker Engine
- Docker Compose
- Apache Airflow 3.4.1
- PostgreSQL 16
- LocalExecutor

## Installation

Clone the connector repository:

    git clone https://github.com/pradeep1103/connector.git

Navigate to the repository:

    cd connector

Execute the installer:

    sudo bash scripts/airflow/install.sh

## Airflow UI

    http://<VM_PUBLIC_IP>:8080

## Useful commands

    cd /opt/airflow

    docker compose ps

    docker compose logs -f airflow-api-server

    docker compose logs -f airflow-scheduler

    docker compose restart

    docker compose down

## Persistent storage

- /opt/airflow/dags
- /opt/airflow/logs
- /opt/airflow/plugins
- /opt/airflow/config
- Docker volume: airflow_postgres-db-volume

## Security

- Credentials are generated in /opt/airflow/.env.
- Do not commit .env to Git.
- Restrict TCP 8080 using GCP firewall rules.
- PostgreSQL is not exposed publicly.
- Never use docker compose down -v unless database deletion is intended.
