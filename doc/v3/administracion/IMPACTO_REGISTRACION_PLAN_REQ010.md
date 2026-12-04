# Impacto en la registración — REQ-010 (Plan y pedidos)

## Qué cambia

| Lugar | Cambio |
|---|---|
| `traz-comp-adm/controllers/Register.php` | `crearEmpresa()` redirige a `elegirPlan` si la sesión de registro no tiene plan; método nuevo `elegirPlan()`; `guardarEmpresa()` llama al paso "plan inicial" de `AltaEmpresa` después del alta |
| `traz-comp-adm/libraries/AltaEmpresa.php` | Paso nuevo "plan inicial" (`plan_inicial()`), compartido por el registro y la Consola |
| `traz-comp-adm/views/register/elegirPlan.php` | Vista nueva del paso; las vistas copiadas (`formulario_page.php`, `crear_empresa_page.php`) **no cambian** |
| `traz-comp-dnato` | **Nada** |
| `API_CORE/empresa`, `COREDataService`, Bonita, AssetPlanner, `configuracion_inicial_empresa_trg` | **Nada** |

## Cómo está hoy (verificado contra el código real)

1. **`Register::crearEmpresa()`** (línea 252): valida la sesión, lee `seg.users`, arma los datos de la vista y muestra `crear_empresa_page`. No toca el plan.
2. **`Register::guardarEmpresa()`** (línea 512): valida, arma `$cleanPost` (nombre, CUIT, descripción, teléfono, email, país/provincia/localidad, imagen), controla el dominio y el duplicado, y:
   - llama a `Empresas->agregarEmpresa($cleanPost)` (directo, **no** `AltaEmpresa::crear`);
   - llama a `postProcesarEmpresa()` → `AltaEmpresa::postProcesar()` (usuarios por defecto, Bonita, roles, establecimiento, extras, evento `alta_registro`);
   - si algo falla, revierte con `Empresas->eliminarEmpresa()` y vuelve al formulario.
3. **`AltaEmpresa::crear()`** (línea 55) es el camino de la **Consola**: pasos 1 (invitar admin), 2 (usuarios por defecto), 3 (establecimiento), 4 (funcionalidades del plan actual), 5 (evento + notificar). Es el lugar natural del paso "plan inicial".
4. Hoy **no existe** ningún paso que fije el plan al registrarse: la empresa queda sin `plan_id` y el pedido de plan no existe.

## Quién lo consume

- **La registración del módulo** (copia de REQ-003): hoy solo se usa en paralelo a DNATO. La web comercial y los correos siguen apuntando a DNATO hasta la redirección final, así que el cambio **no llega a clientes reales** todavía.
- **La Consola** (REQ-008): comparte la librería. Con el paso compartido tiene que hacer exactamente lo mismo que antes (ADM-UC-111 en verde).
- **DocTest**: DNATO-UC-001 a 005 contra la copia pasan a tener el paso de plan (CP-54); contra DNATO no cambian.

## Qué se rompe si falla, y cómo se protege

| Si pasa esto | Efecto | Protección |
|---|---|---|
| `elegirPlan` falla o no hay planes activos | Nadie termina de registrarse en el módulo | Sin planes activos, `crearEmpresa` sigue sin el paso y la empresa arranca en el plan base; si tampoco hay base, sin plan (como hoy). Se registra en el log |
| El paso "plan inicial" falla después de crear la empresa | Empresa a medias | Se revierte con el mismo mecanismo del registro (`eliminarEmpresa`) |
| "Notificar a infra" o el correo fallan | Trazalog no se entera | No frenan el alta; quedan como "fallida" en Registros |
| Se manipula el plan elegido desde el navegador | Empresa nueva con un plan pago sin aprobar | El servidor solo activa planes gratuitos; cualquier otro queda como pedido pendiente |
| Convivencia DNATO / módulo | Empresas de DNATO sin `plan_id` | R1 de REQ-006 trata "sin plan" como todo habilitado; M-3 (REQ-016) las pasa al plan "Completo" |

## Pruebas que se actualizan

- La página de registro del módulo en DocTest suma "Elegí tu plan" ("✔ Seguir con Freemium") para que DNATO-UC-001 a 005 contra la copia sigan en verde.
- ADM-UC-154 (plan gratuito y plan pago) y ADM-UC-111 (alta desde la Consola) en verde.

## Conclusión

El cambio es **acotado y aditivo**: se agrega un paso entre el formulario y los datos de la empresa, y un paso nuevo en la librería que ya existe. No se toca DNATO, ni el alta de empresa del API, ni Bonita, ni el disparador de base. El riesgo real es de **secuencia** (que la empresa quede a medias), y se cubre con la reversión que ya usa el registro.
