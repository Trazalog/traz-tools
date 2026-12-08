# REQ-012 — Descripciones de los pull requests

> Listas para copiar y pegar. **Primero se abre y se une el PR del módulo**; recién después se
> actualiza el puntero en `traz-tools` al commit de `develop` del módulo y se abre el segundo PR.
> Hoy el puntero apunta a `80a76c5` (el commit de la rama del módulo), que es correcto hasta que se
> una el PR; después hay que moverlo al commit de `develop` que lo contenga.
>
> **Estado 2026-12-08:** los dos PR ya están **abiertos en borrador**, con estas descripciones:
> [traz-comp-adm#14](https://github.com/Trazalog/traz-comp-adm/pull/14) y
> [traz-tools#706](https://github.com/Trazalog/traz-tools/pull/706). Quedan en borrador hasta correr
> DocTest en un entorno con la pila completa y pasarlos a revisión.

---

## 1. `traz-comp-adm` → `develop`

**Título:** `feat(adm): vista de presentacion y me interesa [REQ-012]`

```markdown
## Qué cambia

Agrega la vista de presentación de una funcionalidad de otro plan (o con el plan vencido) en
`presentacion/<modulo>/<opcion>`, el botón "👍 Me interesa" que registra el aviso, manda el correo a
los administradores y deja la auditoría, y el enlace desde la fila 💎 de Funcionalidades del Portal.

## Por qué

REQ-012 (ADM-UC-190 a 192, plan aprobado el 2026-12-04). Cierra la parte del módulo de ADM: la vista,
el aviso y el enlace del Portal. Los recursos de datos (`GET /presentacion`, `GET /interes`,
`POST /interes`) y el menú de Tools van en el PR de `traz-tools`.

## Cómo lo verifiqué

- `php -l` en controlador, modelo y las dos vistas: sin errores.
- Comparación campo por campo contra la maqueta `doc/v3/dnato/mockups/vista-esfumada.html`:
  cabecera, tarjeta, plan mínimo con su ícono, texto escapado, fondo de relleno, "Me interesa" y
  "Ver planes". Única diferencia: la primera tarjeta del fondo dice "Activos" en vez de "Procesos
  activos", porque la maqueta aprobada pide un fondo genérico para todas las pantallas.
- Casos ADM-UC-190 a 192 con DocTest escrito (13 pruebas, del lado de `traz-tools`): `typecheck`,
  validador de catálogo (213 casos, 0 problemas) y `playwright --list` en verde.
- **La corrida de navegador no se pudo ejecutar en esta máquina**: no hay VPN al entorno de
  desarrollo (10.142.0.13), ni Apache, MI o base local levantados. Queda pendiente correrla en un
  entorno con la pila completa; no es una falla del requerimiento.
- El circuito de datos se verificó el 2026-12-04 contra el MI local (CAR desplegado, tres recursos
  respondiendo, incluido el doble toque simultáneo → una sola fila y una sola auditoría).

Relacionado: REQ-012 (no hay issue abierto).
```

---

## 2. `traz-tools` → `develop`

**Título:** `feat(adm): presentacion, interes y contador de otro plan [REQ-012]`

```markdown
## Qué cambia

- `ADMDataService.dbs`: recursos nuevos `GET /presentacion/{modulo}/{opcion}`, `GET /interes/...` y
  `POST /interes` (alta + auditoría en una sola sentencia), y el contador `getIntereses`/`getCatalogo`
  deja de contar empresas dadas de baja.
- `menu_helper.php`: la opción sombreada de otro plan navega con `linkTo(url_presentacion)`; si el
  servicio no trae la dirección, mantiene el `return false` de REQ-009.
- Script aditivo del índice único de `seg.intereses` con su vuelta atrás, y la corrida en DEV.
- DocTest de ADM-UC-190 a 192 (13 pruebas) y el puntero del módulo.

## Por qué

REQ-012 (ADM-UC-190 a 192, plan aprobado el 2026-12-04). El módulo `traz-comp-adm` aporta la pantalla
y el aviso; este PR aporta los datos, el menú y las pruebas. El análisis de impacto del menú está
aprobado en `doc/v3/administracion/IMPACTO_MENU_PRESENTACION_REQ012.md`.

## Cómo lo verifiqué

- `php -l` en `menu_helper.php`: sin errores.
- XML del `ADMDataService.dbs`: válido (102 recursos).
- `npm run typecheck`: verde.
- `node --experimental-strip-types generators/validate-catalog.ts`: **213 casos, 0 problemas**.
- `npm run test:list`: **13 pruebas** de ADM-UC-190/191/192 listadas (348 en total).
- Los tres recursos del DataService se desplegaron y probaron el 2026-12-04 contra el MI local:
  presentación, consulta de interés, alta, repetido, dos toques simultáneos (una fila y una
  auditoría), rechazo sin membresía y rechazo de algo que ya está en el plan.
- **`npm run doctest -- --entorno local` no se pudo ejecutar en esta máquina**: no hay VPN al entorno
  de desarrollo (10.142.0.13), ni Apache, MI o base local levantados. Queda pendiente la corrida de
  navegador en un entorno con la pila completa; no es una falla del requerimiento.
- El índice único se corrió en DEV dentro de una transacción, con vuelta atrás probada
  (`doc/v3/administracion/sql/REQ-012-corrida-DEV-2026-12-04.md`).

Relacionado: REQ-012 (no hay issue abierto). Depende del PR del módulo `traz-comp-adm` (se une
primero).
```

---

## Después de unir el PR del módulo

```bash
# 1) Traer el develop del módulo con el PR ya unido y mover el puntero
cd application/modules/traz-comp-adm
git checkout develop
git pull origin develop
git log --oneline -1          # anotar el commit

cd ../../..
git add application/modules/traz-comp-adm
git commit -m "chore(adm): puntero del submodulo al develop del modulo [REQ-012]"
git push origin feature/req-012-visibilidad
```

Si el PR del módulo se unió con merge commit, el puntero queda en ese commit de `develop`; si se
unió con squash, queda en el commit nuevo de `develop` (no en `80a76c5`).
