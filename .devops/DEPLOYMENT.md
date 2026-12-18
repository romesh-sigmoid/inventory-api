# inventory-api: deployment handover

Client profile: `_default` · Cloud: Azure `westeurope` · Environments: dev, prod
Plan: `.devops/deployment-plan.yaml` · Validation: `.devops/validation-report.json` · Consent log: `.devops/consent-log.md`

## 1. Architecture

**Azure Container Apps (Consumption)** runs one image built from the repo. It serves the Express API and static UI on port 3000. The app scales from 0 to N replicas on HTTP concurrency, with probes on `/healthz` (startup, liveness) and `/readyz` (readiness, which checks the database). A **Container Apps Job** runs `node dist/scripts/migrate.js` from the same image before each rollout. Data lives in **Azure Database for PostgreSQL Flexible Server**: B1ms in dev, B2s in prod, always on. `DATABASE_URL` and `ADMIN_API_TOKEN` live in **Key Vault**. The app reads them through a user-assigned managed identity, which also pulls from a per-environment **ACR**. Logs go to **Log Analytics**. GitHub Actions deploys with **OIDC** through a separate identity that Terraform creates; it can only push images and update this app and its job.

Why Container Apps: you asked for scale-to-zero and low cost, and this is a single stateless API with health endpoints and SIGTERM handling. The scorer's top pick, App Service, is always on. AKS would be oversized for one small API.

Secrets never touch Terraform state: they're generated as ephemeral values and written via write-only attributes. To rotate, bump `db_password_version` or `admin_token_version`.

## 2. Files

```
Dockerfile                      multi-stage, node:22-bookworm-slim, non-root, CMD node dist/src/server.js
.dockerignore
.github/workflows/ci-cd.yml     test · infra-validate · build+scan (once) · deploy-dev · deploy-prod (approval)
.github/workflows/deploy-env.yml reusable: push → migrate job → roll app → smoke test → auto-rollback image
infra/terraform/
  versions.tf  variables.tf  main.tf  database.tf  app.tf  github.tf  outputs.tf  .gitignore
  environments/{dev,prod}.tfvars          ← fill in subscription_id, name_suffix, github_repository
  environments/{dev,prod}.backend.hcl     ← fill in state storage names
.devops/  codebase-analysis.json requirements.json recommendation.json deployment-plan.yaml
          validation-report.json consent-log.md DEPLOYMENT.md
```

## 3. Validation

| Check | Target | Status |
|---|---|---|
| terraform fmt | infra/terraform | passed |
| terraform validate (TF 1.17.3, azurerm 4.81.0, random 3.9.1; container) | infra/terraform | passed |
| terraform rules (built-in) | infra/terraform | passed |
| tflint | infra/terraform | blocked: not installed (permission C declined) |
| dockerfile rules (built-in) | Dockerfile | passed |
| hadolint | Dockerfile | blocked: not installed (permission C declined) |
| local end-to-end (build, migrate, run, probes, auth, SIGTERM) | Dockerfile | passed |
| pipeline gate rules (built-in) | ci-cd.yml, deploy-env.yml | passed |
| actionlint | ci-cd.yml, deploy-env.yml | blocked: not installed (permission C declined) |
| secret exposure scan | whole repo | passed |
| terraform plan / what-if | dev, prod | not executed: needs Azure access (E); you run it below |

To unblock the three linters locally (no install): `docker run --rm -v "$PWD:/repo" -w /repo rhysd/actionlint:latest`, `docker run --rm -i hadolint/hadolint < Dockerfile`, `docker run --rm -v "$PWD/infra/terraform:/data" -t ghcr.io/terraform-linters/tflint`.

## 4. Deployment steps (you run; nothing here has been executed)

### 0. One-time prerequisites
- Your Azure login needs **Owner** (or Contributor + User Access Administrator) on each subscription, because Terraform creates role assignments.
- Remote state storage (platform team or you). Example:
  ```bash
  az group create -n rg-tfstate -l westeurope
  az storage account create -n <stateaccount> -g rg-tfstate -l westeurope --sku Standard_LRS --min-tls-version TLS1_2 --allow-blob-public-access false
  az storage container create -n tfstate --account-name <stateaccount> --auth-mode login
  az role assignment create --assignee <your-object-id> --role "Storage Blob Data Contributor" --scope $(az storage account show -n <stateaccount> -g rg-tfstate --query id -o tsv)
  ```
- Fill in `infra/terraform/environments/<env>.backend.hcl` and `<env>.tfvars` (`subscription_id`, `name_suffix`, `github_repository`).
- GitHub: create environments **dev** and **prod**. On **prod**, add required reviewers and restrict deployments to `main`.

### dev
```bash
cd infra/terraform
az login && az account set --subscription <dev-subscription-id>
terraform init -backend-config=environments/dev.backend.hcl                      # E
terraform plan  -var-file=environments/dev.tfvars -out dev.tfplan                  # E
terraform apply dev.tfplan                                                          # F: infrastructure only

# first image, built in Azure as linux/amd64 (a Mac build would be arm64)
ACR=$(terraform output -raw acr_name); TAG=$(git rev-parse HEAD)
az acr build -r "$ACR" -t inventory-api:$TAG ../..                                  # F

# set app_image in environments/dev.tfvars to "$ACR.azurecr.io/inventory-api:$TAG", then:
terraform plan  -var-file=environments/dev.tfvars -out dev.tfplan                  # E
terraform apply dev.tfplan                                                          # F: creates app + migration job + CI roles
az containerapp job start -n $(terraform output -raw migration_job_name) -g $(terraform output -raw resource_group_name)   # F
curl -fsS https://$(terraform output -raw container_app_fqdn)/readyz

# GitHub environment variables for dev (names, not secrets)
for v in AZURE_CLIENT_ID:github_azure_client_id AZURE_TENANT_ID:azure_tenant_id AZURE_SUBSCRIPTION_ID:azure_subscription_id \
         RESOURCE_GROUP:resource_group_name ACR_NAME:acr_name CONTAINER_APP_NAME:container_app_name MIGRATION_JOB_NAME:migration_job_name; do
  gh variable set "${v%%:*}" --env dev --body "$(terraform output -raw ${v#*:})"
done
```

### prod (needs its own authorization)
Run the same sequence with `prod.backend.hcl` / `prod.tfvars`, `--subscription <prod-subscription-id>` and `--env prod`. Use plan file `prod.tfplan`.

### After bootstrap
Every push to `main` runs test → infra-validate → build + Trivy scan, deploys to **dev**, then waits for a **prod** approval. Rollback: re-run an earlier successful workflow run's deploy, or `az containerapp update -n <app> -g <rg> --image <previous image>`. Migrations are forward-only and are not rolled back.

## 5. Open items
1. **`ADMIN_API_TOKEN` defaults to `"dev-token"`** in `src/config.ts`. Container Apps always sets it from Key Vault, but the code should refuse to start without it when `NODE_ENV=production`. This is an app change and wasn't in the write scope.
2. **No `.gitignore`**: `node_modules/` (3,307 files) and `dist/` are committed. Add a `.gitignore` and run `git rm -r --cached node_modules dist`.
3. `README.md` contains only a title (the real docs are in `README copy.md`), and the `.env.example` it mentions doesn't exist.
4. The app connects as the **PostgreSQL admin user**. A dedicated least-privilege role is better. Rotating `db_password_version` briefly breaks running replicas until they restart and pick up the new secret.
5. PostgreSQL uses public access with the "Allow Azure services" rule (TLS + password). For private access, add VNet integration to the Container Apps environment and PostgreSQL.
6. Cold starts with `min_replicas = 0`. Set `min_replicas = 1` in prod if first-request latency matters. PostgreSQL is always on and is the main fixed cost.
7. Placeholders to replace: subscription IDs, `name_suffix`, `github_repository`, and the state storage names.
8. Node 20 is end of life; the image uses Node 22 LTS. Your local Homebrew `node` 19.7 is broken (missing an ICU library), and local Terraform is 1.4.6. The code needs ≥ 1.11.
