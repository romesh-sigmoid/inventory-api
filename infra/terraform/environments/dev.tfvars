environment       = "dev"
location          = "westeurope"
subscription_id   = "00000000-0000-0000-0000-000000000000" # replace with the dev subscription ID
name_suffix       = "abc1"                                 # replace: 3-5 chars, makes ACR/KV/PG names globally unique
github_repository = "OWNER/REPO"                           # replace with the GitHub repo that deploys

# Bootstrap apply 1: leave app_image unset (infrastructure only).
# Bootstrap apply 2 onwards: set app_image and KEEP it set (prevent_destroy guards the app).
# (first image pushed with az acr build; later images are rolled out by the pipeline)
# app_image = "acrinventoryapidevabc1.azurecr.io/inventory-api:<git sha>"

min_replicas                   = 0
max_replicas                   = 2
postgres_sku                   = "B_Standard_B1ms"
postgres_backup_retention_days = 7
key_vault_purge_protection     = false
log_level                      = "debug"
