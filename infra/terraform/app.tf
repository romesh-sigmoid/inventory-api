resource "azurerm_container_app_environment" "this" {
  name                       = "cae-${local.name}"
  location                   = azurerm_resource_group.this.location
  resource_group_name        = azurerm_resource_group.this.name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id
  tags                       = local.tags
}

locals {
  plain_env = {
    NODE_ENV            = "production"
    PORT                = "3000"
    LOG_LEVEL           = var.log_level
    LOW_STOCK_THRESHOLD = tostring(var.low_stock_threshold)
  }
  # container secret name => Key Vault secret (versionless id, so rotations are picked up)
  # DATABASE-URL -> database-url, ADMIN-API-TOKEN -> admin-api-token
  kv_secrets = {
    for s in [azurerm_key_vault_secret.database_url, azurerm_key_vault_secret.admin_api_token] :
    lower(s.name) => s.versionless_id
  }
}

# Created once app_image is set (second apply, after the first image is in ACR).
resource "azurerm_container_app" "api" {
  count = local.deploy_app ? 1 : 0

  name                         = "ca-${local.name}"
  resource_group_name          = azurerm_resource_group.this.name
  container_app_environment_id = azurerm_container_app_environment.this.id
  revision_mode                = "Single"
  tags                         = local.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.app.id]
  }

  registry {
    server   = azurerm_container_registry.this.login_server
    identity = azurerm_user_assigned_identity.app.id
  }

  dynamic "secret" {
    for_each = local.kv_secrets
    content {
      name                = secret.key
      identity            = azurerm_user_assigned_identity.app.id
      key_vault_secret_id = secret.value
    }
  }

  ingress {
    external_enabled           = true
    target_port                = 3000
    transport                  = "auto"
    allow_insecure_connections = false

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = var.min_replicas
    max_replicas = var.max_replicas

    http_scale_rule {
      name                = "http-concurrency"
      concurrent_requests = tostring(var.http_concurrent_requests)
    }

    container {
      name   = "api"
      image  = var.app_image
      cpu    = var.container_cpu
      memory = var.container_memory

      dynamic "env" {
        for_each = local.plain_env
        content {
          name  = env.key
          value = env.value
        }
      }
      env {
        name        = "DATABASE_URL"
        secret_name = "database-url"
      }
      env {
        name        = "ADMIN_API_TOKEN"
        secret_name = "admin-api-token"
      }

      startup_probe {
        transport               = "HTTP"
        port                    = 3000
        path                    = "/healthz"
        interval_seconds        = 5
        failure_count_threshold = 10
      }
      liveness_probe {
        transport        = "HTTP"
        port             = 3000
        path             = "/healthz"
        interval_seconds = 30
      }
      readiness_probe {
        transport        = "HTTP"
        port             = 3000
        path             = "/readyz"
        interval_seconds = 10
      }
    }
  }

  lifecycle {
    # The pipeline rolls out new images; Terraform must not roll them back.
    ignore_changes = [template[0].container[0].image]
    # Guard: a plan without app_image (count 0) would delete the live app. Keep app_image set in tfvars.
    prevent_destroy = true
  }

  depends_on = [
    azurerm_role_assignment.app_acr_pull,
    azurerm_role_assignment.app_kv_secrets_user,
  ]
}

# Runs `npm run migrate` (node dist/scripts/migrate.js) from the same image, before each rollout.
resource "azurerm_container_app_job" "migrate" {
  count = local.deploy_app ? 1 : 0

  name                         = "caj-${local.name}-migrate"
  location                     = azurerm_resource_group.this.location
  resource_group_name          = azurerm_resource_group.this.name
  container_app_environment_id = azurerm_container_app_environment.this.id
  replica_timeout_in_seconds   = 600
  replica_retry_limit          = 0
  tags                         = local.tags

  manual_trigger_config {
    parallelism              = 1
    replica_completion_count = 1
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.app.id]
  }

  registry {
    server   = azurerm_container_registry.this.login_server
    identity = azurerm_user_assigned_identity.app.id
  }

  secret {
    name                = "database-url"
    identity            = azurerm_user_assigned_identity.app.id
    key_vault_secret_id = azurerm_key_vault_secret.database_url.versionless_id
  }

  template {
    container {
      name    = "migrate"
      image   = var.app_image
      cpu     = var.container_cpu
      memory  = var.container_memory
      command = ["node", "dist/scripts/migrate.js"]

      env {
        name        = "DATABASE_URL"
        secret_name = "database-url"
      }
    }
  }

  lifecycle {
    ignore_changes  = [template[0].container[0].image]
    prevent_destroy = true
  }

  depends_on = [
    azurerm_role_assignment.app_acr_pull,
    azurerm_role_assignment.app_kv_secrets_user,
  ]
}
