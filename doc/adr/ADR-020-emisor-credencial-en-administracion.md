# ADR-020 — El ingreso y la credencial de los agentes pasan de DNATO a Administración

## Objetivo

Registra la decisión de Rodolfo de dejar DNATO en desuso con la versión 3.5 y llevar el ingreso de Tools y
el emisor de la credencial (JWT) de los agentes al módulo Administración (`traz-comp-adm`), con el mismo
contrato. Para quien toque identidad, OAuth, WSO2 o el pasaje de servidor. **No** cubre el detalle del
trabajo ni las pruebas: están en [REQ-018](../../requerimientos/REQ-018-corte-dnato.md).

- **Estado:** Aceptado (2026-12-22, Rodolfo)
- **Reemplaza en parte:** ADR-008 (quién emite: DNATO → Administración; la validación en el APIM no cambia),
  ADR-016 y ADR-A10 (el emisor de `issueConsola` y del token de máquina pasa a Administración)
- **Relacionado:** ADR-009 (`empr_id` en el backend JWT), ADR-019 (marca por dominio), IDR-004 (versión de PHP)

---

## Contexto

- Tools y DNATO comparten la sesión de PHP en archivos de la misma máquina. El pasaje de Tools a un
  servidor nuevo con PHP 8.5 rompe el ingreso si DNATO no se muda, y no se quiere llevar DNATO.
- Administración (REQ-001 a REQ-017) ya copió el ingreso y la registración de DNATO y corre dentro de Tools.
- DNATO sigue emitiendo la credencial de los agentes: OAuth (`authorize`, `token`, JWKS), `issueMaquina` y
  `issueConsola`, firmada en RS256.
- El integrador (`JwtValidator.xml`) valida con una clave pública fija y el emisor `trazalog-dnato`; el
  APIM, con un Key Manager federado que lee las claves públicas de DNATO.

## Opciones

1. **Llevar el emisor a Administración tal cual.** Mismas claves, mismo emisor y mismos datos.
2. Emitir desde WSO2 (APIM). Obliga a cambiar los agentes y las validaciones.
3. Dejar un DNATO mínimo solo para emitir. No resuelve el bloqueo del pasaje.

## Decisión

Opción 1.

- Administración expone las mismas rutas de OAuth que DNATO, con el mismo par de claves, el mismo valor
  de `iss` (`trazalog-dnato`) y los mismos datos en la credencial.
- La constante `DNATO` de cada servidor pasa a apuntar a Administración; así el núcleo y los submódulos
  cambian de destino sin tocar sus archivos. El nombre de la constante no se cambia.
- DNATO queda en desuso con la versión 3.5 y se apaga cuando también se mudan las pantallas de
  Conocimiento (REQ-020). Su repositorio queda congelado.

## Consecuencias

- El integrador de WSO2 y el motor de agentes no cambian código; cambian direcciones de configuración
  (Key Manager del APIM, descubrimiento de OAuth, `AGENTE_DNATO_TOKEN_URL`).
- Los nombres heredados (`DNATO`, `DNATO_ISSUER`, `trazalog-dnato`, `dnato-public-key.pem`) quedan como
  deuda de nombres: cambiarlos obliga a tocar el integrador y los submódulos.
- La vuelta atrás es volver las direcciones a DNATO mientras esté encendido.
