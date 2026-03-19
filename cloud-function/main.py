import os
import io
import functions_framework
from google.cloud import storage
from PIL import Image

THUMBNAILS_BUCKET = os.environ["THUMBNAILS_BUCKET"]
THUMBNAIL_SIZE = (200, 200)
SUPPORTED_TYPES = {"image/jpeg", "image/png", "image/webp", "image/gif"}

storage_client = storage.Client()


@functions_framework.cloud_event
def generate_thumbnail(cloud_event):
    """Se dispara cuando se crea un objeto en el bucket de imágenes."""
    data = cloud_event.data

    source_bucket_name = data["bucket"]
    source_blob_name = data["name"]
    content_type = data.get("contentType", "")

    # Ignorar archivos que no son imágenes soportadas
    if content_type not in SUPPORTED_TYPES:
        print(f"Tipo '{content_type}' no soportado para '{source_blob_name}'. Ignorando.")
        return

    print(f"Procesando: gs://{source_bucket_name}/{source_blob_name}")

    # Descargar la imagen original
    source_bucket = storage_client.bucket(source_bucket_name)
    source_blob = source_bucket.blob(source_blob_name)
    image_data = source_blob.download_as_bytes()

    # Generar thumbnail
    image = Image.open(io.BytesIO(image_data))
    image.thumbnail(THUMBNAIL_SIZE)

    # Convertir a bytes
    output = io.BytesIO()
    output_format = _get_pil_format(content_type)
    image.save(output, format=output_format)
    output.seek(0)

    # Subir thumbnail al bucket de destino
    dest_bucket = storage_client.bucket(THUMBNAILS_BUCKET)
    thumb_blob_name = f"thumb_{source_blob_name}"
    dest_blob = dest_bucket.blob(thumb_blob_name)

    dest_blob.upload_from_file(output, content_type=content_type)

    print(f"Thumbnail guardado: gs://{THUMBNAILS_BUCKET}/{thumb_blob_name}")


def _get_pil_format(content_type: str) -> str:
    """Mapea content-type a formato PIL."""
    mapping = {
        "image/jpeg": "JPEG",
        "image/png": "PNG",
        "image/webp": "WEBP",
        "image/gif": "GIF",
    }
    return mapping.get(content_type, "JPEG")
