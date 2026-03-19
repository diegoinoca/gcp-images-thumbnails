variable "project_id" {
  description = "ID del proyecto de GCP"
  type        = string
}

variable "region" {
  description = "Región de GCP para los recursos"
  type        = string
  default     = "us-central1"
}

variable "images_bucket_name" {
  description = "Nombre del bucket para imágenes originales"
  type        = string
}

variable "thumbnails_bucket_name" {
  description = "Nombre del bucket para thumbnails"
  type        = string
}

variable "cloud_run_image" {
  description = "Imagen Docker del servicio Cloud Run (ej: gcr.io/PROJECT/image-api:latest)"
  type        = string
}
