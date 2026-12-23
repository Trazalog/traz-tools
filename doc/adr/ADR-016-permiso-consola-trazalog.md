# ADR-016 — Permiso de la consola de Trazalog (rol del experto y del curador en el JWT)

## Objetivo

- 📌 Formaliza **cómo sabe el motor de los agentes quién es experto o curador de Trazalog**: un permiso (JWT) nuevo que emite Dnato.
- 👤 Para el PM y quien revise identidad. Hay que leerlo antes de unir la rama de Dnato `feat/AGENTE-PRUEBAS-01-consola-trazalog`.
- 🚫 **No cubre** las pantallas ni la lógica de curaduría ([plan-faustino-consola-trazalog.md](../agente/plan-faustino-consola-trazalog.md)), ni el permiso de usuario de siempre o el de máquina (ADR-009, ADR-A10), que no cambian.

- **Estado:** Aceptado (aprobado por el PM el 2026-12-03). **Actualización 2026-12-22 (REQ-020, ADR-020):** la consola y el emisor del permiso pasaron de DNATO a Administración (`traz-comp-adm`, controlador `Conocimiento`, `JwtIssuer::issueConsola`) con el mismo contrato; donde este documento dice Dnato, hoy es Administración. Además entra el súper usuario, como curador
- **Fecha:** 2026-12-03
- **Contexto de decisión:** decisión A del plan de la consola de Trazalog, aprobada por el PM el 2026-12-02: «El permiso que emite Dnato lleva esa empresa y el rol». La forma concreta, que es lo que se aprueba acá, la propuso el agente.
- **Relacionado:** ADR-008 y ADR-009 (identidad por JWT), ADR-A4 (curaduría, con el cambio de la decisión B), ADR-A10 (permiso de máquina)

---

## Contexto

- Faustino y la curaduría pasan a la **consola de Trazalog**, en Dnato, con dos roles: **Experto Trazalog** y **Curador Trazalog** (plan, §4).
- La etapa 1 dejó al motor esperando dos claims que hoy **ningún permiso trae**:
  - `rol_trazalog`, con el valor `experto` o `curador`;
  - `usr_id`, para saber qué experto es.
- Sin esos claims, el motor rechaza todo `/trazalog/*`, y eso es lo seguro.
- El permiso de usuario de hoy (`JwtIssuer::issue()`) viaja a Claude.ai y al APIM. Sumarle claims le cambiaría el contrato a todos los usuarios, incluidos los de los clientes.

## Decisión

1. **Un permiso aparte para la consola:** `JwtIssuer::issueConsola()`.
   - Tiene el mismo emisor, la misma firma, el mismo `aud` y el mismo `azp` que el de usuario.
   - Suma `usr_id` (`seg.users.id`) y `rol_trazalog`.
   - Se marca con `token_tipo: "consola"`.
   - Vive 300 segundos.
2. **El rol sale de la base y nunca del navegador.** Se toma el rol de la membresía (`seg.memberships_users.role`) del usuario **en la empresa de Trazalog**:
   - «Experto Trazalog» → `experto`.
   - «Curador Trazalog» → `curador`.
   - Si el usuario tiene los dos, gana curador.
   - Un rol con el mismo nombre en otra empresa no cuenta.
   - Los nombres y la empresa son configuración (`application/config/consola_trazalog.php`). En DEV la empresa es «INTERNA», la 9000.
3. **El permiso nunca llega al navegador.**
   - La pantalla habla con `consola/motor/<acción>` de Dnato.
   - El servidor de Dnato controla la sesión, la empresa y el rol, y emite el permiso.
   - Después llama al motor, y solo para las acciones de una lista fija.
4. **La sesión tiene que ser de la empresa de Trazalog.** Quien entró con la empresa de un cliente ve un aviso y no pasa (decisión A del plan).

## Por qué

- **No toca el permiso de nadie más.** Los usuarios de los clientes y el permiso de máquina siguen igual.
- **Se emite al momento y vive poco.** Si a alguien le sacan el rol, deja de entrar en la llamada siguiente, sin esperar que se venza un permiso de 24 horas.
- **El rol es una membresía más.** Se administra con las mismas pantallas de usuarios de siempre; no hace falta una tabla ni una columna nueva.

## Consecuencias

- ⚠️ **El motor no valida la firma.** Lee los claims y confía en que algo adelante ya la validó (ADR-008 y ADR-009).
  - En local, Dnato llama directo al motor (`http://127.0.0.1:8099`).
  - En un ambiente compartido, `AGENTE_MOTOR_URL` tiene que apuntar a la ruta del APIM que valida el permiso, **nunca al motor directo**.
  - El APIM tiene que aceptar `token_tipo: "consola"`. Es la misma firma, así que en principio sí, pero **está por verificar**.
- Hay que dar de alta los roles «Experto Trazalog» y «Curador Trazalog» en la empresa de Trazalog de cada ambiente. En DEV los crea `scripts/dev/agentes-prueba/preparar_prueba.py --solo-trazalog`.
- Cuando se migre al Dnato nuevo, se reescribe este emisor con el mismo contrato de claims. El motor no cambia.
