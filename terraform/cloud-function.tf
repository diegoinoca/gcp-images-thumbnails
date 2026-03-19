# ---------------------------------------------------------------------------
# Service Account para Cloud Function
# ---------------------------------------------------------------------------
resource "google_service_account" "function_sa" {
  account_id   = "thumbnail-generator-sa"
  display_name = "Thumbnail Generator Cloud Function SA"
  project      = var.project_id

  depends_on = [google_project_service.required_apis]
}

# ---------------------------------------------------------------------------
# Empaquetar el código fuente de la Cloud Function
# ---------------------------------------------------------------------------
data "archive_file" "function_source" {
  type        = "zip"
  source_dir  = "${path.module}/../cloud-function"
  output_path = "${path.module}/tmp/cloud-function-source.zip"
}

# Bucket temporal para el código fuente de la función
resource "google_storage_bucket" "function_source" {
  name     = "${var.project_id}-gcf-source"
  location = var.region
  project  = var.project_id

  uniform_bucket_level_access = true
  force_destroy               = true

  depends_on = [google_project_service.required_apis]
}

resource "google_storage_bucket_object" "function_source_zip" {
  name   = "cloud-function-source-${data.archive_file.function_source.output_md5}.zip"
  bucket = google_storage_bucket.function_source.name
  source = data.archive_file.function_source.output_path
}

# ---------------------------------------------------------------------------
# Cloud Function v2 — Generación de thumbnails
# ---------------------------------------------------------------------------
resource "google_cloudfunctions2_function" "thumbnail_generator" {
  name     = "thumbnail-generator"
  location = var.region
  project  = var.project_id

  build_config {
    runtime     = "python312"
    entry_point = "generate_thumbnail"

    source {
      storage_source {
        bucket = google_storage_bucket.function_source.name
        object = google_storage_bucket_object.function_source_zip.name
      }
    }
  }

  service_config {
    min_instance_count    = 0
    max_instance_count    = 5
    available_memory      = "512Mi"
    timeout_seconds       = 120
    service_account_email = google_service_account.function_sa.email

    environment_variables = {
      THUMBNAILS_BUCKET = google_storage_bucket.thumbnails.name
    }
  }

  # Trigger: se dispara al crear un objeto en el bucket de imágenes
  event_trigger {
    trigger_region = var.region
    event_type     = "google.cloud.storage.object.v1.finalized"

    event_filters {
      attribute = "bucket"
      value     = google_storage_bucket.images.name
    }

    retry_policy = "RETRY_POLICY_RETRY"
  }

  depends_on = [
    google_project_service.required_apis,
    google_storage_bucket.images,
    google_storage_bucket.thumbnails,
  ]
}
