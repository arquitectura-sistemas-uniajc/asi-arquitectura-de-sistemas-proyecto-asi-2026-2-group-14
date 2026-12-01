# ADR 0003: Voto único, atómico y anónimo en PostgreSQL

- **Estado:** aceptada
- **Fecha:** 2026-11-29

## Contexto
El reto de VotoU es la jornada de elección: muchos estudiantes votan a la vez y el
sistema no puede perder, duplicar ni atribuir un voto. Un estudiante no debe poder votar
dos veces aunque envíe la petición simultáneamente desde dos pestañas, y nadie debe poder
saber por quién votó otro.

## Decisión
`POST /api/registros` ejecuta todo dentro de una transacción de PostgreSQL:
1. Verifica que el código estudiantil no haya votado.
2. Suma 1 al contador de la plancha (`UPDATE items SET cantidad = cantidad + 1`).
3. Inserta en `registros` el código estudiantil **sin** la plancha elegida (`item_id = NULL`).

La columna `registros.persona` tiene restricción `UNIQUE`: es la última barrera contra el
doble voto cuando dos peticiones llegan a la vez; la base responde con error 23505 y la
API devuelve 409. Quién votó (`registros`) y por quién (`items.cantidad`) quedan separados.

## Alternativas descartadas
- **Validar el doble voto solo en la API (SELECT y luego INSERT, sin restricción):** dos peticiones simultáneas pasan la verificación a la vez y el estudiante vota dos veces.
- **Guardar cada voto con su plancha y contar con `COUNT(*)`:** el recuento sería trivial, pero se podría reconstruir quién votó por quién, rompiendo el voto secreto.
- **Encolar los votos y escribirlos después:** absorbe picos de carga, pero un fallo de la cola pierde votos y el estudiante no recibe confirmación inmediata; incumple RNF-05.

## RNF que la justifica
- **RNF-05:** 100 % de los intentos de doble voto con el mismo identificador estudiantil son rechazados (`409`), verificado con pruebas de concurrencia que repiten el mismo código y comparan `registros` con la suma de `items.cantidad`.
- **RNF-01 y RNF-02:** la transacción debe mantener p95 ≤ 300 ms con 150 usuarios concurrentes (25 req/s) y ≥ 99 % de éxito con 300 usuarios durante 3 minutos.

## Consecuencias
- El `UPDATE` del contador bloquea la fila de la plancha durante la transacción: los votos a la misma plancha se serializan. Es el precio de la consistencia fuerte.
- `registros` e `items` viven en la misma base, así que padrón y recuento siempre cuadran, pero la base es un punto de contención y de falla (ver ADR 0001).

## Evento de reversión
Se reemplaza por contadores fragmentados o una cola con confirmación duradera si la
prueba de carga incumple RNF-01 o RNF-02 por la serialización de votos sobre una misma
plancha, o si el requisito pasa a ser auditoría individual de votos.