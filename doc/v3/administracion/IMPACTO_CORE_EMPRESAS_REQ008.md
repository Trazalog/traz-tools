# REQ-008 · Análisis de impacto del núcleo

> **Aprobado por Pablo (desarrollador) el 2026-12-02.** Habilita las Tareas 4 a 11 del plan
> bajo su responsabilidad. No hay aprobación de Rodolfo registrada en este documento.

Qué toca REQ-008 del sistema que hoy usa la producción, quién lo consume y qué se puede romper. Lo
aprueba Rodolfo **antes** de construir las Tareas 4 a 11 del plan.

## 1. `core.empresas` — escritura desde los recursos nuevos

### Columnas que se escriben

| Columna | Qué la usa hoy |
|---|---|
| `estado` (`activa`/`suspendida`) y `estado_plan` (`vigente`/`vencido`) | REQ-006/007 (el Portal, el servicio "visible"), el login copiado (REQ-007 filtra por estado) |
| `plan_id` y `plan_vence` | REQ-005/006 (matriz, funcionalidades, topes), REQ-006 (plan de la empresa) |
| `eliminado` | el listado de Empresas, el ADMDataService, el `getEmpresasDeUsuario` de COREDataService |
| `nombre` | se une a `seg.memberships_users."group"`; **no se edita** (duda de ADM-UC-112) |
| `descripcion`, `cuit`, `telefono`, `email`, `pais_id` | el `getEmpresa` de COREDataService (la ficha y el Portal), el control de duplicados |
| `image` / `imagepath` | el logo, que se muestra en la Consola, el listado y el Portal |
| `contacto_admin` | el mensaje de suspensión (REQ-007) |
| `moneda`, `idioma` (nuevas) | nadie todavía (optativas) |
| `empr_id_mysql` | el `getEmpresaPorEmprIdMysql` de COREDataService (el puente con la base legacy). **No se toca.** |

### Lectores revisados

- **COREDataService** (`getEmpresa`, `getEmpresaPorEmprIdMysql`, `getEmpresasDeUsuario`, `POST /empresa`):
  el `getEmpresa` devuelve `descripcion`, `cuit`, `telefono`, `email` y `empr_id_mysql` **sin filtrar
  `eliminado`**.
- **ADMDataService** (REQ-005/006/007): filtra `e.eliminado = false` en todas las consultas.
- **El disparador de alta** (toolsCOREAPI): hoy le da al superadministrador el rol Administrador en cada
  empresa nueva; **no se modifica** en este requerimiento.
- **AssetPlanner**: recibe el `empr_id` por el API de alta; no lee `core.empresas` directamente.

### 🔎 Hallazgo

El `getEmpresa` de COREDataService **no filtra `eliminado`**: una empresa dada de baja seguiría
resolviéndose por ese servicio. Como la baja del módulo es lógica y reversible, se propone:

- **Mantener** el `getEmpresa` como está (lo usa el Portal para el nombre, y dar de baja no borra nada).
- **La baja siempre después de suspender**: primero se suspende (corta el acceso en el módulo y el login
  copiado) y recién después se da de baja lógica. Así el acceso ya está cortado aunque algún lector no
  mire `eliminado`.
- El listado de Empresas y el ADMDataService ya filtran por su cuenta.

## 2. La librería `AltaEmpresa`

Hoy la orquestación vive en `Register::guardarEmpresa()` + `postProcesarEmpresa()` y hace, en orden:

1. `POST /empresa` (toolsCOREAPI: Bonita, AssetPlanner y el disparador).
2. `crearUsuariosPorDefecto` (usuario@, almacen@… con el dominio del correo del administrador).
3. `alinearPasswordBpm`.
4. `asignarRolesAUsuario('Administrador')`.
5. `crearEstablecimientoDefectoEmpresa`.
6. `aprovisionarExtrasConfigurables` (roles y actores extra de la instancia).
7. Si algo falla, **revierte** la empresa y lista qué falló.

Se mueve **sin cambiar lo que hace** a `libraries/AltaEmpresa.php`, y tanto el registro copiado como la
Consola la llaman. Riesgo: que el registro cambie de comportamiento. **Prueba:** DNATO-UC-002 a 005 (el
circuito de alta) en verde antes y después.

## 3. La tarea programada del proceso diario

- **Qué hace:** recorre las empresas con plan gratuito o de prueba y avisa / vence según las fechas.
- **Cómo corre:** por **línea de comandos**, una vez por día (00:10 de San Juan), con un cron del
  servidor. Igual que el refresco de indicadores que ya existe.
- **Riesgo:** si el cron no está o falla, nadie se entera. Mitigación: el proceso deja una fila en
  Registros con el resultado y la fecha de la última corrida, y `empresa.vencer_plan` en la auditoría.
- **No se toca** ninguna tarea programada existente.

## 4. Pruebas de regresión propuestas (para la Tarea 13 y la revisión)

1. **DNATO-UC-002 a 005** contra el registro copiado: el alta funciona igual que antes de sacar la
   librería.
2. **El alta desde la Consola** crea lo mismo que el registro (mismos usuarios por defecto, mismo
   establecimiento, mismos roles).
3. **El Portal y el listado de Empresas** muestran el logo nuevo y, sin logo, la inicial.
4. **Un given-de-baja** no aparece en el listado salvo con su filtro; suspender corta el acceso antes.
5. **El proceso diario** no repite avisos ni vencimientos, y recupera los días que no corrió.

## 5. Conclusión

- El cambio de esquema es **aditivo** (columnas optativas, tabla nueva, filas nuevas en `core.tablas`).
- El punto delicado es **`core.empresas` + la librería de alta**: se mueve sin cambiar el comportamiento
  y se prueba con el circuito de alta de DNATO.
- La tarea programada se documenta con su observabilidad; no se toca nada existente.
