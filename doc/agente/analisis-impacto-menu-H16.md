# Análisis de impacto · arreglo del armado del menú (H-16)

## Objetivo

- 📌 Es el **análisis de impacto que exige `CLAUDE.md`** antes de tocar código del núcleo, para el arreglo del armado del menú lateral de Tools (`application/helpers/menu_helper.php`).
- 👤 Para el PM, que lo aprueba o no **antes de unir la rama**.
- 🚫 **No cubre** los permisos de los agentes en sí (H-1, en [hallazgos.md](hallazgos.md)) ni la consulta del menú en el integrador (`getMenuByUserPermission`), que no cambia.

- Fecha: 2026-12-02. Rama: `feat/AGENTE-PRUEBAS-01`.
- Estado: **implementado en la rama, pendiente de tu aprobación**. No está desplegado en ningún ambiente compartido. Lo pediste en la ronda 2 («hacé todo ahora»), pero `CLAUDE.md` pide tu OK explícito sobre este análisis antes de unirlo.

## 1. Cómo está en producción

- `application/helpers/menu_helper.php` es **idéntico en `master`, `develop-v3.5` y esta rama** antes del arreglo: último cambio en `master`, «Arreglo de menu, para cargado en BD…» (f22f5efc).
- Lo llama **un solo lugar**: `application/controllers/Dash.php`, línea 27 (`$data['menu'] = menu($aux)`), con lo que devuelve `COREDataService /menu` (`getMenuByUserPermission`).

## 2. Qué hace hoy y dónde falla

La regla que quiso implementar el autor, que se mantiene igual:

| Caso | Qué se muestra |
|---|---|
| Padre (nivel 1) no habilitado | Nada |
| Padre habilitado, algún hijo habilitado | **Solo** los hijos habilitados |
| Padre habilitado, ningún hijo habilitado | Todos los hijos (asignar el padre da los hijos) |

**El error:** el código decide hijo por hijo, a medida que los recorre. Si el **primer** hijo no está habilitado, ya lo escribe como «ningún hijo habilitado». Los habilitados que vienen después **se pierden**, y los no habilitados de antes **quedan a la vista**.

```mermaid
flowchart LR
  P["Agente Minero ✅"] --> H1["1° Feedback del agente ❌"]
  P --> H2["2° Capturar conocimiento ✅"]
  H1 -->|hoy| V1["se muestra 😬"]
  H2 -->|hoy| V2["se pierde 🐞"]
  H1 -->|con el arreglo| N1["no se muestra"]
  H2 -->|con el arreglo| N2["se muestra ✅"]
```

## 3. Qué cambia

- Se juntan los hijos de cada padre y **se decide al final**, con la misma regla de la tabla.
- El HTML de cada ítem (clases, `onclick='linkTo(…)'`, íconos, títulos) es **el mismo texto**. Cambia solo que cada padre ahora cierra su `</ul></li>`: antes quedaban abiertos y el navegador los cerraba solo.
- Niveles 3 o más: la versión anterior no los mostraba y esta tampoco.

## 4. Qué lo consume y qué se puede romper

| Quién | Riesgo | Cómo se controló |
|---|---|---|
| Todos los usuarios de Tools (menú lateral) | Que un menú que hoy se ve bien cambie | Comparación de los **362 pares usuario–empresa de DEV**, viejo contra nuevo (ver §5) |
| El panel de los agentes (`layout/Admin.php` busca `traz-comp-agente/agente` en el HTML del menú) | Que deje de aparecer el botón | Los hijos del agente siguen en el HTML para los mismos usuarios (el administrador, los expertos y el operario de prueba) |
| AdminLTE (despliegue del menú) | Que un padre no se despliegue | Misma estructura: `li.treeview > a + ul.treeview-menu` |

## 5. Cómo se verificó

- En la terminal local, con la VPN: se corrió la consulta real del menú para **todos** los pares usuario–empresa de `seg.memberships_users` en DEV (362) y se armó el menú con la versión vieja y con la nueva, comparando qué ve cada uno.
- **Resultado: 360 iguales y 2 distintos.** Los 2 son usuarios de la empresa Fabrica_Neumaticos:
  - **Hoy** ven en «Tareas Grupo» 6 opciones que no tienen asignadas y **no ven «Pedidos Trabajo»**, que sí tienen.
  - **Con el arreglo** ven solo «Pedidos Trabajo».
  - Es el mismo error que H-16.
- Los usuarios de la prueba de los agentes no aparecen entre los distintos porque en DEV ya se rodeó el error poniendo «Capturar conocimiento» primero. Con el orden anterior, el experto lo perdía.
- ⚠️ **Supuesto:** producción puede tener casos así que DEV no tiene. Por la comparación, el arreglo solo cambia los casos donde hoy se muestra algo no asignado y se esconde algo asignado.

## 6. Si se aprueba

1. Unir la rama (como parte del PR #689) y desplegar Tools como siempre: es un archivo PHP, sin base ni integrador.
2. Avisar a quien administre Fabrica_Neumaticos, o a cualquier cliente con casos así: van a dejar de ver opciones que no tenían asignadas.
3. Si no se aprueba: se vuelve atrás el archivo y queda el rodeo de DEV (el orden del menú de los agentes en `preparar_prueba.py`).
