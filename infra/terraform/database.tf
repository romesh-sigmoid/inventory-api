# Azure Database for PostgreSQL Flexible Server. Always on: it does not scale to zero.
ephemeral "random_password" "db_admin" {
  length  = 32
  special = false # keeps DATABASE_URL free of characters that need URL-encoding
}

resource "azurerm_postgresql_flexible_server" "this" {
  name                              = "psql-${local.name}-${var.name_suffix}"
  location                          = azurerm_resource_group.this.location
  resource_group_name               = azurerm_resource_group.this.name
  version                           = var.postgres_version
  sku_name                          = var.postgres_sku
  storage_mb                        = var.postgres_storage_mb
  backup_retention_days             = var.postgres_backup_retention_days
  geo_redundant_backup_enabled      = false
  public_network_access_enabled     = true
  administrator_login               = var.postgres_admin_login
  administrator_password_wo         = ephemeral.random_password.db_admin.result
  administrator_password_wo_version = var.db_password_version
  tags                              = local.tags

  authentication {
    password_auth_enabled = true
  }

  lifecycle {
    ignore_changes = [zone, high_availability[0].standby_availability_zone]
    # Holds the inventory data. Remove deliberately before any destroy.
    prevent_destroy = true
  }
}

resource "azurerm_postgresql_flexible_server_database" "this" {
  name      = var.postgres_database_name
  server_id = azurerm_postgresql_flexible_server.this.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

# Consumption Container Apps have no static outbound IP; this rule admits Azure-hosted
# clients only (server still requires TLS + password). Use VNet integration for private access.
resource "azurerm_postgresql_flexible_server_firewall_rule" "azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_postgresql_flexible_server.this.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

resource "azurerm_monitor_diagnostic_setting" "postgres" {
  name                       = "diag-${local.name}-psql"
  target_resource_id         = azurerm_postgresql_flexible_server.this.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id

  enabled_log {
    category = "PostgreSQLLogs"
  }
}

# No sslmode in the URL: the app configures TLS itself (verify on unless PGSSLMODE=disable).
resource "azurerm_key_vault_secret" "database_url" {
  name             = "DATABASE-URL"
  key_vault_id     = azurerm_key_vault.this.id
  value_wo         = "postgres://${var.postgres_admin_login}:${ephemeral.random_password.db_admin.result}@${azurerm_postgresql_flexible_server.this.fqdn}:5432/${var.postgres_database_name}"
  value_wo_version = var.db_password_version
  content_type     = "text/plain"
  tags             = local.tags

  depends_on = [azurerm_role_assignment.deployer_kv_secrets_officer]
}
