# REQ-008 · Handoff para retomar

**Fecha:** 2026-12-02
**Rama:** `feature/req-008-consola-empresas` en `traz-tools` y en el submódulo `traz-comp-adm`.
**Últimos commits de código:** `b39dd84e` (traz-tools) y `07d7299` (traz-comp-adm).
**PRs (borrador):**
- https://github.com/Trazalog/traz-comp-adm/pull/9
- https://github.com/Trazalog/traz-tools/pull/696

> Para retomar: leer este archivo y arrancar por **“Primer paso”**. No hace falta volver a
> investigar lo ya resuelto.

## Estado

- Plan y análisis de impacto aprobados por Pablo (desarrollador) el 2026-12-02.
- Script de base corrido en DEV con vuelta atrás probada.
- T4 a T12 implementadas y pusheadas.
- DataService desplegado en DEV y verificado: 110 empresas / 545 personas, filtros,
  paginación y CSV.
- Registro copiado (`traz-comp-adm`) corregido y probado con un recorrido PHP propio:
  registro, activación, contraseña, información adicional y formulario de alta **pasan**.
- DocTest ADM: la última corrida completa marcó solo 2 fallas de ADM (botones “Exportar” y
  “Dadas de baja”); ya se corrigieron, pero **no se volvieron a correr**.

## Bloqueo actual

El `POST /tools/core/empresa` del WSO2 de DEV **cuelga**: corta a los 180 s con 0 bytes.
La base, los triggers y Bonita responden; no hay locks. La request se traba en el MI antes
de llegar a la base.

- API: `_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/apis/toolsCOREAPI.xml`
  (resource `POST /empresa`).
- Query: `.../data-services/COREDataService.dbs`, `setEmpresa` (línea ~309).
- Endpoint: `http://10.142.0.13:8280/tools/core/empresa`.

## Primer paso (mañana)

1. Reiniciar el WSO2 MI de `10.142.0.13` (o al menos `COREDataService` / `toolsCOREAPI`).
2. Correr el alta:

```powershell
cd C:\xampp\htdocs\traz-tools\doctest
npm run test:alta-empresa
```

Ese test usa la identidad de `traz-comp-adm`, correo con puntos y reintenta si el email ya
existe. Debe llegar a “Registro Completado”.

Si después del reinicio sigue colgado, redeployar en el servidor:

```bash
cd /var/www/html
sh traz-tools/scripts/deploy/deploytools.sh develop traz-tools
```

## Después del alta

1. Repetir DocTest de ADM:

```powershell
cd C:\xampp\htdocs\traz-tools\doctest
npm run doctest -- nuevos --entorno local
```

2. Si queda verde, pasar los PRs #9 y #696 a “Ready for review”. No mergear sin aprobación.
3. Revisar que el `.dbs` desplegado siga siendo el de la rama (incluye el conteo de lugares
   sin superusuarios).

## Deuda aparte (no bloquea el alta)

- El proceso diario no se corrió para no mandar correos ni vencer empresas de prueba.
- El contrato de “Notificar a infra” sigue sin acordarse.
- Las pruebas de ADM son smoke, no flujos completos.
- La Consola usa `AltaEmpresa::crear` y el registro `postProcesar`: son dos funciones de la
  misma librería, no un único camino.

## Comandos útiles

```powershell
# estado de los repos
git status --short
git -C application/modules/traz-comp-adm status --short

# correr una sola prueba
cd doctest
npm run test:alta-empresa

# suite de lo nuevo de la rama
npm run doctest -- nuevos --entorno local
```
