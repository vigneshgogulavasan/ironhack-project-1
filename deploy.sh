#!/usr/bin/env bash
# deploy.sh: deploys the voting app on the three servers. Run it from the root of the repository after terraform apply.
#
# What a good deploy script does:
#   - strict mode (set -euo pipefail)
#   - the addresses come from `terraform output`, never typed by hand
#   - the order is: the data machine first, then the worker, then the web machine
#   - a health check after each tier, and a non-zero exit if anything fails
#   - idempotent: running it twice breaks nothing
#
# The application's code is in this repository (vote/, worker/, result/), and every server must run the same code.
set -euo pipefail
cd "$(dirname "$0")"

echo "=== Step 1: Bootstrap S3 bucket ==="

cd terraform/bootstrap

terraform init -input=false

terraform apply \
  -auto-approve \
  -input=false

echo "=== Step 2: Retrieve bucket name ==="

BUCKET_NAME=$(terraform output -raw terraform_state_bucket)

cd ..

echo "=== Step 3: Initialize remote backend ==="

if [ -f "terraform.tfstate" ]; then
    echo "Existing local state detected. Migrating to S3..."
    echo $BUCKET_NAME

    terraform init \
      -input=false \
      -migrate-state \
      -backend-config="bucket=${BUCKET_NAME}"
else
    echo "No local state detected. Initializing S3 backend..."

    terraform init \
      -input=false \
      -backend-config="bucket=${BUCKET_NAME}"
fi

echo "=== Step 4: Deploy infrastructure ==="

terraform plan -out=tfplan

terraform apply -auto-approve tfplan

rm -f tfplan

echo "=== Deployment completed successfully ==="

