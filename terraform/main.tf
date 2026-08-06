# ==============================================================================
# 1. ARTIFACT REGISTRY
# ==============================================================================
resource "google_artifact_registry_repository" "repo" {
  location      = var.region
  repository_id = var.artifact_repository_name
  description   = "Docker repository for Workpay Node.js application"
  format        = "DOCKER"
}

# ==============================================================================
# 2. CLOUD SQL (PostgreSQL db-f1-micro)
# ==============================================================================
resource "google_sql_database_instance" "postgres" {
  name                = "workpay-postgres-db"
  database_version    = "POSTGRES_15"
  region              = var.region
  deletion_protection = false

  settings {
    tier      = "db-f1-micro"
    disk_size = 10
    disk_type = "PD_SSD"

    ip_configuration {
      ipv4_enabled = true
    }

    backup_configuration {
      enabled = false
    }
  }
}


resource "google_sql_database" "database" {
  name     = "workpay_db"
  instance = google_sql_database_instance.postgres.name
}

resource "google_sql_user" "db_user" {
  name     = var.db_user
  instance = google_sql_database_instance.postgres.name
  password = var.db_password
}

# ==============================================================================
# 3. IDENTITY AND ACCESS MANAGEMENT (IAM)
# ==============================================================================
resource "google_service_account" "cloud_run_sa" {
  account_id   = "workpay-run-sa"
  display_name = "Cloud Run Service Account for Workpay App"
}

# Corrected .member reference includes "serviceAccount:" prefix automatically
resource "google_project_iam_member" "cloudsql_client" {
  project = var.project_id
  role    = "roles/cloudsql.client"
  member  = google_service_account.cloud_run_sa.member
}

# ==============================================================================
# 4. CLOUD RUN SERVICE
# ==============================================================================
resource "google_cloud_run_v2_service" "app" {
  name     = "workpay-app-service"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.cloud_run_sa.email

    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello:latest"

      ports {
        container_port = 8080
      }

      env {
        name  = "POSTGRES_USER"
        value = "workpay_user"
        }
      env {
        name  = "POSTGRES_PASSWORD"
        value = var.db_password
        }
      env {
        name  = "POSTGRES_DB"
        value = "workpay_db"
        }
      env {
        name  = "POSTGRES_HOST"
        value = "/cloudsql/project-fbc7414d-d935-4907-9cb:asia-south1:workpay-postgres-db"
}

      volume_mounts {
        name       = "cloudsql"
        mount_path = "/cloudsql"
      }
    }

    volumes {
      name = "cloudsql"
      cloud_sql_instance {
        instances = [google_sql_database_instance.postgres.connection_name]
      }
    }
  }

  lifecycle {
    ignore_changes = [
      template[0].containers[0].image,
    ]
  }
}

# ==============================================================================
# 5. ACCESS RESTRICTION
# ==============================================================================
resource "google_cloud_run_v2_service_iam_member" "interviewer_invoker" {
  for_each = toset(var.interviewer_emails)

  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.app.name
  role     = "roles/run.invoker"
  member   = "user:${each.value}"
}