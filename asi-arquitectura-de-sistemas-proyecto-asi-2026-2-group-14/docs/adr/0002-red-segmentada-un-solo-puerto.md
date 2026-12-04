# ADR 0002: Un solo puerto publicado y redes internas segmentadas

- **Estado:** aceptada
- **Fecha:** 2026-11-29

## Contexto
El sistema maneja votos. La API y la base de datos no deben ser alcanzables desde internet.
La VPC no tiene NAT Gateway para evitar un costo por hora.

## Decisión
Solo el proxy publica el puerto 80. La API y la base no tienen `ports` en Compose. Las
redes Docker `aplicacion` y `datos` son `internal: true`. El grupo de seguridad abre
únicamente 80 (todo internet) y 22 (solo la IP del administrador).

## Alternativas descartadas
- **Publicar la API en el puerto 3000:** amplía la superficie de ataque sin beneficio; el proxy ya la expone en `/api/`.
- **Publicar 5432 restringido a la IP del administrador:** facilita administrar la base, pero una regla mal puesta la expone, y esa IP cambia.
- **Base de datos en la subred privada (segunda instancia o RDS):** requiere otra instancia y una salida a internet para descargar imágenes (NAT, que cobra por hora), lo que compromete RNF-07. Es la meta a futuro, no la de este hito.

## RNF que la justifica
**RNF-04:** 0 puertos de base de datos accesibles desde internet. Se verifica con las
reglas de entrada del grupo de seguridad y las pruebas de aislamiento de `despliegue.md`
(`curl IP:3000` con timeout y `Test-NetConnection IP -Port 5432` en False).

## Consecuencias
Hay dos barreras independientes (grupo de seguridad y Docker). La administración de la
base solo es posible entrando por SSH al servidor.

## Evento de reversión
Se mueve la base a la subred privada cuando se agregue un segundo servidor de aplicación,
o cuando un requisito de cumplimiento exija que la base no comparta máquina con el proxy.