# ---------------------------------------------------------------------------
# Service Account para Cloud Run
# ---------------------------------------------------------------------------
resource "google_service_account" "cloud_run_sa" {
  account_id   = "image-api-sa"
  display_name = "Image API Cloud Run SA"
  project      = var.project_id

  depends_on = [google_project_service.required_apis]
}

# ---------------------------------------------------------------------------
# Cloud Run — API de subida de imágenes
# ---------------------------------------------------------------------------
resource "google_cloud_run_v2_service" "image_api" {
  name     = "image-api"
  location = var.region
  project  = var.project_id

  template {
    service_account = google_service_account.cloud_run_sa.email

    containers {
      image = var.cloud_run_image

      ports {
        container_port = 8080
      }

      env {
        name  = "IMAGES_BUCKET"
        value = google_storage_bucket.images.name
      }

      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
      }

      startup_probe {
        http_get {
          path = "/"
        }
        initial_delay_seconds = 0
        timeout_seconds       = 3
        period_seconds        = 10
        failure_threshold     = 3
      }
    }

    scaling {
      min_instance_count = 0
      max_instance_count = 5
    }
  }

  depends_on = [google_project_service.required_apis]
}

# Permitir invocación pública (sin autenticación) al API
resource "google_cloud_run_v2_service_iam_member" "invoker" {
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.image_api.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
