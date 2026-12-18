# Remote state for prod. Storage account is created out of band by the platform team.
# Values are names, not secrets. Auth uses your Azure AD login (no access keys).
resource_group_name  = "<state resource group>"   # set by the platform team
storage_account_name = "<state storage account>"  # set by the platform team
container_name       = "tfstate"
key                  = "inventory-api/prod.tfstate"
use_azuread_auth     = true
