"use strict";

const express = require("express");
const multer = require("multer");
const { Storage } = require("@google-cloud/storage");
const { v4: uuidv4 } = require("uuid");
const path = require("path");

const app = express();
const storage = new Storage();
const upload = multer({ storage: multer.memoryStorage(), limits: { fileSize: 10 * 1024 * 1024 } });

const BUCKET_NAME = process.env.IMAGES_BUCKET;
if (!BUCKET_NAME) {
  console.error("La variable de entorno IMAGES_BUCKET es obligatoria");
  process.exit(1);
}

const ALLOWED_TYPES = ["image/jpeg", "image/png", "image/webp", "image/gif"];

// Health check
app.get("/", (_req, res) => {
  res.json({ status: "ok", bucket: BUCKET_NAME });
});

// Subir una imagen
app.post("/upload", upload.single("image"), async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({ error: "No se envió ningún archivo. Usa el campo 'image'." });
    }

    if (!ALLOWED_TYPES.includes(req.file.mimetype)) {
      return res.status(400).json({ error: `Tipo no soportado: ${req.file.mimetype}` });
    }

    const ext = path.extname(req.file.originalname) || ".jpg";
    const filename = `${uuidv4()}${ext}`;
    const bucket = storage.bucket(BUCKET_NAME);
    const blob = bucket.file(filename);

    await blob.save(req.file.buffer, {
      contentType: req.file.mimetype,
      metadata: {
        originalName: req.file.originalname,
      },
    });

    const publicUrl = `https://storage.googleapis.com/${BUCKET_NAME}/${filename}`;

    res.status(201).json({
      message: "Imagen subida exitosamente",
      filename,
      publicUrl,
    });
  } catch (err) {
    console.error("Error al subir imagen:", err);
    res.status(500).json({ error: "Error interno al subir la imagen" });
  }
});

// Listar imágenes
app.get("/images", async (_req, res) => {
  try {
    const [files] = await storage.bucket(BUCKET_NAME).getFiles();
    const images = files.map((f) => ({
      name: f.name,
      size: f.metadata.size,
      contentType: f.metadata.contentType,
      publicUrl: `https://storage.googleapis.com/${BUCKET_NAME}/${f.name}`,
      created: f.metadata.timeCreated,
    }));
    res.json({ count: images.length, images });
  } catch (err) {
    console.error("Error al listar imágenes:", err);
    res.status(500).json({ error: "Error interno al listar imágenes" });
  }
});

const PORT = parseInt(process.env.PORT, 10) || 8080;
app.listen(PORT, () => {
  console.log(`Image API escuchando en puerto ${PORT}`);
});
