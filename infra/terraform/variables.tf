variable "subscription_id" {
  description = "Target Azure subscription ID for this environment."
  type        = string
}

variable "app" {
  description = "Application name used in resource names and tags."
  type        = string
  default     = "inventory-api"
}

variable "environment" {
  description = "Environment name (dev or prod)."
  type        = string
  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "westeurope"
}

variable "name_suffix" {
  description = "Short lowercase alphanumeric suffix (3-5 chars) that makes globally unique names (ACR, Key Vault, PostgreSQL) unique."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9]{3,5}$", var.name_suffix))
    error_message = "name_suffix must be 3-5 lowercase letters or digits."
  }
}

variable "github_repository" {
  description = "GitHub repository allowed to deploy via OIDC, as owner/name."
  type        = string
  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "github_repository must look like owner/name."
  }
}

variable "app_image" {
  description = "Image used when the Container App and migration job are first created (e.g. acr.azurecr.io/inventory-api:<sha>). Leave null for the first apply (infrastructure only). Later image rollouts are done by the pipeline; Terraform ignores image changes."
  type        = string
  default     = null
}

# --- Container App sizing and scaling ---
variable "container_cpu" {
  type    = number
  default = 0.25
}

variable "container_memory" {
  type    = string
  default = "0.5Gi"
}

variable "min_replicas" {
  type    = number
  default = 0
}

variable "max_replicas" {
  type    = number
  default = 3
}

variable "http_concurrent_requests" {
  description = "Concurrent requests per replica before scaling out."
  type        = number
  default     = 50
}

variable "log_level" {
  type    = string
  default = "info"
}

variable "low_stock_threshold" {
  type    = number
  default = 10
}

# --- PostgreSQL ---
variable "postgres_version" {
  type    = string
  default = "16"
}

variable "postgres_sku" {
  type    = string
  default = "B_Standard_B1ms"
}

variable "postgres_storage_mb" {
  type    = number
  default = 32768
}

variable "postgres_backup_retention_days" {
  type    = number
  default = 7
}

variable "postgres_database_name" {
  type    = string
  default = "inventory"
}

variable "postgres_admin_login" {
  type    = string
  default = "inventoryadmin"
}

# --- Secret rotation: bump to generate and write a new value (never stored in state) ---
variable "db_password_version" {
  description = "Increment to rotate the PostgreSQL admin password and the DATABASE-URL secret together."
  type        = number
  default     = 1
}

variable "admin_token_version" {
  description = "Increment to rotate the ADMIN-API-TOKEN secret."
  type        = number
  default     = 1
}

variable "key_vault_purge_protection" {
  type    = bool
  default = false
}

variable "log_retention_days" {
  type    = number
  default = 30
}
