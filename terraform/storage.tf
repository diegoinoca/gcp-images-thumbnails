# ---------------------------------------------------------------------------
# Bucket de imágenes — público, versionado, lifecycle 90 días
# ---------------------------------------------------------------------------
resource "google_storage_bucket" "images" {
  name     = var.images_bucket_name
  location = var.region
  project  = var.project_id

  uniform_bucket_level_access = true
  force_destroy               = true

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      age = 90
    }
    action {
      type = "Delete"
    }
  }

  depends_on = [google_project_service.required_apis]
}

# Acceso público de lectura al bucket de imágenes
resource "google_storage_bucket_iam_member" "images_public_read" {
  bucket = google_storage_bucket.images.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}

# ---------------------------------------------------------------------------
# Bucket de thumbnails (privado)
# ---------------------------------------------------------------------------
resource "google_storage_bucket" "thumbnails" {
  name     = var.thumbnails_bucket_name
  location = var.region
  project  = var.project_id

  uniform_bucket_level_access = true
  force_destroy               = true

  depends_on = [google_project_service.required_apis]
}
