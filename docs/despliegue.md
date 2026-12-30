# Cómo desplegar

Guía paso a paso para publicar una versión. La configuración de producción está en `infraestructura.md`.

Hay dos partes, y se despliegan por separado:

- **API**: la publicás vos con un script, desde tu máquina.
- **App**: se publica sola en cada push a `main` (`.github/workflows/pages.yml`).

**Primero la API, después la app.** La app nueva puede necesitar algo que la API vieja no tiene. Si en
`apps/backend` y `packages/maktub_core` no cambió nada desde el último deploy, saltea el paso 5.

## 1. Mirar qué entra

Desde la raíz del repo, en tu rama:

```bash
git status                                  # sin cambios sueltos
git fetch
git log --oneline HEAD..origin/main         # vacío: la rama está al día con main
git log --oneline origin/main..HEAD         # lo que se va a publicar
git diff --stat origin/main...HEAD -- apps/backend packages/maktub_core   # ¿hay que desplegar la API?
```

Si un cambio modifica los datos o la forma de usarlos, anotá qué hay que hacer antes en producción.

## 2. Tests y analyzers

Con Docker corriendo (los tests de la API usan Mongo):

```bash
docker compose up -d
(cd packages/maktub_core && dart test && dart analyze)
(cd packages/design-system/maktub_ui && flutter test && flutter analyze)
(cd apps/backend && dart test && dart analyze)
(cd apps/frontend && flutter test && flutter analyze)
```

- Todo tiene que terminar en "All tests passed!". GitHub vuelve a correr los tests, salvo los de la API,
  y si uno falla **no publica la app**.
- Si falla un test, mirá qué espera. Si el cambio de pantalla fue a propósito, se actualiza el test. Si no,
  encontró un error.
- `flutter analyze` termina con error también por avisos "info". Esos no frenan el deploy; los "error", sí.

## 3. Probar a mano

`make dev`, y recorré lo que cambió. Cortalo con Ctrl+C.

## 4. Subir la versión

En `apps/frontend/pubspec.yaml`, línea `version:`. Por ejemplo, de `1.7.1+9`:

- entran funciones nuevas: `1.8.0+10`;
- solo arreglos chicos: `1.7.2+10`;
- el número después del `+` sube siempre, en cada deploy.

```bash
git add apps/frontend/pubspec.yaml
git commit -m "Versión 1.8.0+10: resumen de lo que entra"
git push
```

## 5. Desplegar la API

```bash
gcloud auth login                           # solo si la sesión venció
ORIGENES_PERMITIDOS=https://ariadnavillagra.github.io scripts/desplegar-backend.sh
```

**No te olvides de `ORIGENES_PERMITIDOS`.** El script pisa el valor de producción: sin él, la API queda
andando pero el navegador le bloquea todos los pedidos a la app.

El script construye, compila y publica. Publica lo que hay en tu carpeta, no lo que está en GitHub, así que
corrélo sin cambios sueltos. Al final comprobá:

```bash
curl https://maktub-api-312703406459.europe-north1.run.app/health
# {"estado":"ok"}

curl -si -H "Origin: https://ariadnavillagra.github.io" \
  https://maktub-api-312703406459.europe-north1.run.app/health | grep -i allow-origin
# access-control-allow-origin: https://ariadnavillagra.github.io
```

Si la segunda no devuelve nada, faltó `ORIGENES_PERMITIDOS`: volvé a correr el script con la variable.

## 6. Publicar la app

1. En GitHub, abrí un pull request de tu rama a `main` y mergealo.
2. En la pestaña **Actions**, esperá a que "PWA en GitHub Pages" quede en verde.
3. Abrí <https://ariadnavillagra.github.io/maktub-barbell-club/>. Si sigue la versión anterior, cerrá la app
   del todo y volvé a abrirla: el service worker guarda una copia.

## 7. Comprobar en producción

- Entrá con tu usuario y abrí la sesión del día.
- Revisá lo que cambió en esta versión.
- Mirala también en el celular, que es donde se usa.

## Si algo sale mal

- **La app no se publicó:** en Actions, abrí la corrida en rojo y mirá qué paso falló. Producción sigue con la
  versión anterior.
- **La app nueva tiene un error:** en GitHub, "Revert" en el pull request y mergealo. Se publica la anterior.
- **La API nueva tiene un error:** volvé a la revisión anterior. Estos comandos todavía no se probaron en este
  proyecto:

  ```bash
  gcloud run revisions list --service maktub-api --region europe-north1 --project maktub-514012
  gcloud run services update-traffic maktub-api --region europe-north1 --project maktub-514012 \
    --to-revisions NOMBRE_DE_LA_REVISION=100
  ```

  El tráfico queda fijo en esa revisión. Después de desplegar el arreglo, corré el segundo comando con
  `--to-latest` en lugar de `--to-revisions …`.
- **Otros problemas conocidos:** `troubleshooting.md`.

## Ejemplo: versión 1.8.0+10

Lo que se hizo en este deploy, como referencia:

1. **Cambio pedido:** sacar los ciclos. Primero se buscó dónde se usaban y se definió qué pasa al terminar las 4
   semanas (decisión PL9 en `diseno.md`).
2. **Regla:** el cálculo de la semana está en un solo lugar, `packages/maktub_core/lib/src/reglas/ciclo.dart`, y lo
   usan la API y la app. Se cambió ahí, y después los textos de las pantallas.
3. **Tests:** se corrieron **antes** de tocar nada. Ya había 12 fallos, de refactors anteriores: los más eran tests
   viejos, pero aparecieron también controles perdidos y un botón visible para quien no podía usarlo.
4. **Datos:** no hizo falta migrar. Antes del deploy, un plan activo con más de 4 semanas se copia como plan nuevo,
   se publica y se asigna.
5. **API primero:** cambió `maktub_core`, y la semana la calcula la API.
