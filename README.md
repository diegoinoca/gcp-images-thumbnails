# GCP Images & Thumbnails

Solución serverless en Google Cloud Platform para subir imágenes vía REST API y generar thumbnails automáticamente.

## Arquitectura

```mermaid
    ---
    config:
      layout: elk
      theme: mc
      look: classic
    ---
    flowchart LR
          Client([Cliente])
      
          subgraph CloudRun["Cloud Run"]
              API["image-api(Node.js + Express)PORT 8080"]
          end
      
          subgraph Storage["Cloud Storage"]
              ImagesBucket["images-bucketPublicoVersionadoTTL 90 dias"]
              ThumbsBucket["thumbnails-bucketPrivado"]
          end
      
          subgraph Events["Eventarc"]
              Trigger["object.finalize(via Pub/Sub)"]
          end
      
          subgraph CF["Cloud Function v2"]
              Func["thumbnail-generator(Python 3.12 + PIL)200x200 px"]
          end
      
          Client -- "POST /upload(image/*)" --> API
          Client -- "GET /images" --> API
          API -- "storage.upload()" --> ImagesBucket
          ImagesBucket -- "finalize event" --> Trigger
          Trigger --> Func
          Func -- "read original" --> ImagesBucket
          Func -- "write thumb_*" --> ThumbsBucket
      
          style CloudRun fill:#4285F4,color:#fff
          style Storage fill:#34A853,color:#fff
          style Events fill:#FBBC04,color:#000
          style CF fill:#EA4335,color:#fff
    
```


## Requisitos previos

- [Terraform](https://www.terraform.io/) >= 1.5
- [Google Cloud SDK](https://cloud.google.com/sdk) (`gcloud`)
- Docker
- Proyecto de GCP con facturación habilitada


## Despliegue

### 1. Construir y subir la imagen Docker del API

```bash
export PROJECT_ID="tu-project-id"

cd api/
docker build -t gcr.io/$PROJECT_ID/image-api:latest .
docker push gcr.io/$PROJECT_ID/image-api:latest
```

> usar Artifact Registry en lugar de GCR.

### 2. Configurar Terraform

```bash
cd terraform/
cp terraform.tfvars.example terraform.tfvars
# Edita terraform.tfvars con tus valores reales
```

### 3. Aplicar infraestructura

```bash
terraform init
terraform plan
terraform apply
```

### 4. Probar el API

```bash
# Health check
curl $(terraform output -raw cloud_run_url)

# Subir una imagen
curl -X POST \
  -F "image=@/ruta/a/foto.jpg" \
  $(terraform output -raw cloud_run_url)/upload

# Listar imágenes
curl $(terraform output -raw cloud_run_url)/images
```

## Estructura del proyecto

```
├── terraform/
│   ├── main.tf                  # Provider y versiones
│   ├── variables.tf             # Variables de entrada
│   ├── outputs.tf               # Salidas
│   ├── apis.tf                  # APIs habilitadas
│   ├── storage.tf               # Buckets (imágenes + thumbnails)
│   ├── cloud-run.tf             # Cloud Run + SA
│   ├── cloud-function.tf        # Cloud Function v2 + SA
│   ├── iam.tf                   # Permisos IAM
│   └── terraform.tfvars.example # Variables de ejemplo
├── api/
│   ├── Dockerfile               # Imagen Docker
│   ├── package.json             # Dependencias Node.js
│   └── index.js                 # Express API
├── cloud-function/
│   ├── main.py                  # Generador de thumbnails
│   └── requirements.txt         # Dependencias Python
└── README.md
```

## Endpoints del API

| Método | Ruta      | Descripción                  |
|--------|-----------|------------------------------|
| GET    | `/`       | Health check                 |
| POST   | `/upload` | Subir imagen (campo `image`) |
| GET    | `/images` | Listar imágenes del bucket   |

## Notas

- El bucket de imágenes es **público** (lectura). Las URLs de las imágenes son accesibles directamente.
- El **versionamiento** está habilitado en el bucket de imágenes.
- Los objetos se **eliminan automáticamente** a los 90 días (lifecycle rule).
- Los thumbnails se generan a **200×200 px** manteniendo la proporción.
- La Cloud Function usa **Eventarc** (evento `object.finalize`) para dispararse automáticamente.
