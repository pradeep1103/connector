# Connector Infrastructure

GCP infrastructure managed using Terraform and Terragrunt.

## Project

- GCP Project: connector-logic-project
- Environment: dev
- Region: us-central1
- IaC: Terraform + Terragrunt

## Architecture

### Network
- VPC
- Subnets
- Firewall
- Cloud DNS
- VPC Peering

### Workloads
- app01
- app02
- app03
- Load Balancer

### Data
- GCS

## Remote State

GCS bucket:
connector-logic-project-674537709413

## Deployment

Each Terragrunt unit is independently deployable.

Example:

cd live/dev/us-central1/network/vpc
terragrunt plan
terragrunt apply
# connector
