# Values for GitHub environment variables (none are secrets).
output "resource_group_name" {
  value = azurerm_resource_group.this.name
}

output "acr_name" {
  value = azurerm_container_registry.this.name
}

output "acr_login_server" {
  value = azurerm_container_registry.this.login_server
}

output "container_app_name" {
  value = "ca-${local.name}"
}

output "container_app_fqdn" {
  value = local.deploy_app ? azurerm_container_app.api[0].ingress[0].fqdn : null
}

output "migration_job_name" {
  value = "caj-${local.name}-migrate"
}

output "key_vault_name" {
  value = azurerm_key_vault.this.name
}

output "postgres_fqdn" {
  value = azurerm_postgresql_flexible_server.this.fqdn
}

output "github_azure_client_id" {
  description = "AZURE_CLIENT_ID for the GitHub environment."
  value       = azurerm_user_assigned_identity.github.client_id
}

output "azure_tenant_id" {
  value = data.azurerm_client_config.current.tenant_id
}

output "azure_subscription_id" {
  value = var.subscription_id
}
