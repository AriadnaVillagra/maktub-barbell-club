# Infraestructura

Producción, secretos, backup y hosting. Los valores sensibles no están acá: viven en Secret Manager o en el `.env` local (no se sube a git; nombres en `.env.example`). Las razones de cada elección están en `diseno.md` (feature F0 y decisión P10c).

## Hosting

Todo en capa gratuita:

- **PWA**: GitHub Pages, publicada por `.github/workflows/pages.yml`, con base path `/maktub-barbell-club/`.
- **API**: Google Cloud Run en `europe-north1`, como contenedor Docker plano (`dart_frog build` genera el Dockerfile).
- **Base de datos**: MongoDB Atlas M0.

## Producción

- API: `https://maktub-api-312703406459.europe-north1.run.app`.
- Proyecto de GCP: `maktub-514012` (es el valor por defecto de `PROYECTO` en los scripts).
- La API corre con la cuenta de servicio `maktub-api`, que lee los secretos de Secret Manager.
- Cloud Run escala a cero (arranque en frío de 1–2 s) y corre con `max-instances=1` (ver "Multi-dispositivo" en `diseno.md`).
- Presupuestos del proyecto: un tope de gasto de $5 en Cloud Run y un presupuesto de $5 solo de alertas.

## Variables de entorno del backend

| Variable | Secreto en producción | Uso |
|---|---|---|
| `MONGO_URL` | `mongo-url` | Conexión a Mongo; por defecto `mongodb://localhost:27018/maktub`. Ver `troubleshooting.md` › base `test`. |
| `TOKEN_SECRET` | `token-secret` | Clave HMAC de los tokens de acceso, de 32 caracteres o más. Sin ella se usa una aleatoria por proceso, que alcanza para desarrollo. |
| `ORIGENES_PERMITIDOS` | — | Orígenes CORS separados por comas, por ejemplo `https://<usuario>.github.io`. `http://localhost:<cualquier puerto>` está siempre permitido. |
| `GOOGLE_CLIENT_ID` | — | Client ID de OAuth que se valida en el login con Google. |

## Atlas

- La red acepta `0.0.0.0/0` porque Cloud Run no tiene IP de salida fija.
- El usuario de la base (nombre en `ATLAS_DB_USER` del `.env`) tiene el rol predefinido "Read and write to any database", no el de administrador de Atlas. Alcanza para crear índices y para el `mongodump` del backup.

## Backup

Un `mongodump` diario corre como el job de Cloud Run `maktub-backup` y escribe en `gs://maktub-514012-backups`, con retención de 30 días. Se programa desde `europe-west1` porque Cloud Scheduler no está disponible en `europe-north1`.

## Scripts

El paso a paso de un deploy está en `despliegue.md`.

```bash
scripts/gcp-preparar.sh                                # preparación única de GCP (idempotente)
# despliega la API (requiere `gcloud auth login`); sin ORIGENES_PERMITIDOS deja a la app sin acceso
ORIGENES_PERMITIDOS=https://<usuario>.github.io scripts/desplegar-backend.sh
scripts/programar-backup.sh                            # programa el backup diario
```

## Pendientes

- [ ] Cambiar el usuario de la base en Atlas: el nombre actual quedó en el historial de git. Crear uno nuevo con el mismo rol, actualizar el secreto `mongo-url`, redesplegar, borrar el viejo y actualizar `ATLAS_DB_USER` en el `.env`.
