# ---------------------------------------------------------------------------
# IAM — Permisos para Cloud Run SA
# ---------------------------------------------------------------------------

# La SA de Cloud Run necesita escribir en el bucket de imágenes
resource "google_storage_bucket_iam_member" "cloud_run_images_writer" {
  bucket = google_storage_bucket.images.name
  role   = "roles/storage.objectCreator"
  member = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}

# ---------------------------------------------------------------------------
# IAM — Permisos para Cloud Function SA
# ---------------------------------------------------------------------------

# La SA de la función necesita leer del bucket de imágenes
resource "google_storage_bucket_iam_member" "function_images_reader" {
  bucket = google_storage_bucket.images.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.function_sa.email}"
}

# La SA de la función necesita escribir en el bucket de thumbnails
resource "google_storage_bucket_iam_member" "function_thumbnails_writer" {
  bucket = google_storage_bucket.thumbnails.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.function_sa.email}"
}

# ---------------------------------------------------------------------------
# IAM — Eventarc necesita permisos sobre el bucket de imágenes
# ---------------------------------------------------------------------------

# La SA del agente de GCS necesita publicar eventos
data "google_storage_project_service_account" "gcs_account" {
  project = var.project_id
}

resource "google_project_iam_member" "gcs_pubsub_publisher" {
  project = var.project_id
  role    = "roles/pubsub.publisher"
  member  = "serviceAccount:${data.google_storage_project_service_account.gcs_account.email_address}"
}

# La SA de la función necesita poder recibir eventos de Eventarc
resource "google_project_iam_member" "function_eventarc_receiver" {
  project = var.project_id
  role    = "roles/eventarc.eventReceiver"
  member  = "serviceAccount:${google_service_account.function_sa.email}"
}

resource "google_project_iam_member" "function_run_invoker" {
  project = var.project_id
  role    = "roles/run.invoker"
  member  = "serviceAccount:${google_service_account.function_sa.email}"
}
