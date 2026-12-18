data "azurerm_client_config" "current" {}

locals {
  name    = "${var.app}-${var.environment}" # {app}-{env}
  compact = replace(var.app, "-", "")       # for names that forbid dashes
  tags = {
    app         = var.app
    environment = var.environment
  }
  deploy_app = var.app_image != null
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_log_analytics_workspace" "this" {
  name                = "log-${local.name}"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_retention_days
  tags                = local.tags
}

# --- Registry (admin user disabled; pulls via managed identity) ---
resource "azurerm_container_registry" "this" {
  name                = "acr${local.compact}${var.environment}${var.name_suffix}"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  sku                 = "Basic"
  admin_enabled       = false
  tags                = local.tags
}

# --- Workload identity used by the Container App and the migration job ---
resource "azurerm_user_assigned_identity" "app" {
  name                = "id-${local.name}"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  tags                = local.tags
}

resource "azurerm_role_assignment" "app_acr_pull" {
  scope                = azurerm_container_registry.this.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.app.principal_id
  principal_type       = "ServicePrincipal"
}

# --- Key Vault (RBAC). Name shortened to stay within the 24-char limit. ---
resource "azurerm_key_vault" "this" {
  name                       = "kv-invapi-${var.environment}-${var.name_suffix}"
  location                   = azurerm_resource_group.this.location
  resource_group_name        = azurerm_resource_group.this.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true
  soft_delete_retention_days = 7
  purge_protection_enabled   = var.key_vault_purge_protection
  tags                       = local.tags
}

# Whoever runs Terraform writes the secrets.
resource "azurerm_role_assignment" "deployer_kv_secrets_officer" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

# The app identity only reads them.
resource "azurerm_role_assignment" "app_kv_secrets_user" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.app.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_monitor_diagnostic_setting" "kv" {
  name                       = "diag-${local.name}-kv"
  target_resource_id         = azurerm_key_vault.this.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id

  enabled_log {
    category = "AuditEvent"
  }
}

# Generated per run, never written to state. Applied only when the *_version variable changes.
ephemeral "random_password" "admin_api_token" {
  length  = 48
  special = false
}

resource "azurerm_key_vault_secret" "admin_api_token" {
  name             = "ADMIN-API-TOKEN"
  key_vault_id     = azurerm_key_vault.this.id
  value_wo         = ephemeral.random_password.admin_api_token.result
  value_wo_version = var.admin_token_version
  content_type     = "text/plain"
  tags             = local.tags

  depends_on = [azurerm_role_assignment.deployer_kv_secrets_officer]
}
