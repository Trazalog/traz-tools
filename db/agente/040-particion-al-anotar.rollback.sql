-- Vuelve atras 040: las particiones ya creadas quedan (tienen datos).
\set ON_ERROR_STOP on
DROP FUNCTION IF EXISTS agente.asegurar_particion_actual();
