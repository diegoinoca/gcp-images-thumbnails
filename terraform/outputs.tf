output "images_bucket_url" {
  description = "URL del bucket de imágenes"
  value       = "gs://${google_storage_bucket.images.name}"
}

output "thumbnails_bucket_url" {
  description = "URL del bucket de thumbnails"
  value       = "gs://${google_storage_bucket.thumbnails.name}"
}

output "cloud_run_url" {
  description = "URL del servicio Cloud Run (API)"
  value       = google_cloud_run_v2_service.image_api.uri
}

output "cloud_function_url" {
  description = "URL de la Cloud Function"
  value       = google_cloudfunctions2_function.thumbnail_generator.url
}
