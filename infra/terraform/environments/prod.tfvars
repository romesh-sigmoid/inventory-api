environment       = "prod"
location          = "westeurope"
subscription_id   = "00000000-0000-0000-0000-000000000000" # replace with the prod subscription ID
name_suffix       = "abc1"                                 # replace: 3-5 chars, makes ACR/KV/PG names globally unique
github_repository = "OWNER/REPO"                           # replace with the GitHub repo that deploys

# Bootstrap apply 1: leave app_image unset (infrastructure only).
# Bootstrap apply 2 onwards: set app_image and KEEP it set (prevent_destroy guards the app).
# (first image pushed with az acr build; later images are rolled out by the pipeline)
# app_image = "acrinventoryapiprodabc1.azurecr.io/inventory-api:<git sha>"

# Scale to zero kept (low traffic). Set min_replicas = 1 to avoid cold starts.
min_replicas                   = 0
max_replicas                   = 3
container_cpu                  = 0.5
container_memory               = "1Gi"
postgres_sku                   = "B_Standard_B2s"
postgres_backup_retention_days = 14
key_vault_purge_protection     = true
log_level                      = "info"
