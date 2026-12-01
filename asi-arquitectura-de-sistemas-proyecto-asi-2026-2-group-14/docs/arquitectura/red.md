# Plan de red de VotoU

Región: us-east-1 · Zona de disponibilidad: ⟦us-east-1a⟧ · Diagrama: ![](red.png) (fuente: `red.drawio`)

Este plan describe lo que existe en AWS, creado con el asistente "VPC and more".

## 1. Recursos de red

| Recurso | Nombre | Valor | Función |
|---|---|---|---|
| VPC | votou-vpc | 10.0.0.0/16 | Red privada propia del proyecto |
| Subred pública | ⟦votou-subnet-public1-us-east-1a⟧ | ⟦10.0.0.0/20⟧ | Aloja la instancia votou-web |
| Subred privada | ⟦votou-subnet-private1-us-east-1a⟧ | ⟦10.0.128.0/20⟧ | Sin recursos hoy; sin ruta a internet |
| Internet Gateway | ⟦votou-igw⟧ | ⟦igw-…⟧ | Única salida/entrada entre la VPC e internet |
| NAT Gateway | ninguno | n/a | Se descartó porque cobra por hora (ver RNF de costo) |
| Instancia | votou-web (t3.micro) | ⟦10.0.x.x⟧ privada + IP pública variable | Ejecuta proxy, api y db con Docker Compose |

## 2. Tablas de rutas

| Tabla | Destino | Objetivo | Efecto |
|---|---|---|---|
| ⟦votou-rtb-public⟧ (subred pública) | 10.0.0.0/16 | local | Tráfico interno de la VPC |
| | 0.0.0.0/0 | igw-… | Hace pública a la subred |
| ⟦votou-rtb-private1-us-east-1a⟧ (subred privada) | 10.0.0.0/16 | local | Solo tráfico interno |

La subred privada **no tiene** la ruta `0.0.0.0/0`: nada puede entrar ni salir hacia internet desde ella.

## 3. Una regla por cada comunicación

| # | Origen → Destino | Puerto/Protocolo | Mecanismo que lo permite o bloquea | Justificación |
|---|---|---|---|---|
| 1 | Internet → proxy (EC2) | 80/TCP | SG `sg-votou-web` entrada HTTP desde 0.0.0.0/0; Docker publica `80:80` | Los votantes entran por un solo punto |
| 2 | Administrador → EC2 | 22/TCP | SG entrada SSH solo desde la IP del administrador | Solo el equipo administra el servidor |
| 3 | proxy → api | 3000/TCP | Red Docker `aplicacion` (internal) | El proxy reenvía `/api/`; la API no se publica |
| 4 | api → db | 5432/TCP | Red Docker `datos` (internal) | Solo la API necesita la base |
| 5 | EC2 → internet (salida) | 443/TCP | SG: salida permitida; ruta 0.0.0.0/0 → IGW | Descargar Docker e imágenes al arrancar |
| 6 | Internet → api | 3000/TCP | **Bloqueado**: sin regla en el SG y sin `ports` en Compose | La API solo es accesible vía proxy |
| 7 | Internet → db | 5432/TCP | **Bloqueado**: sin regla en el SG y sin `ports` en Compose | La base no tiene camino desde internet |

## 4. Por qué la base de datos no es alcanzable desde internet

Hay dos barreras independientes:
1. El grupo de seguridad no tiene regla de entrada para 5432 (ni para 3000).
2. Docker no publica el puerto 5432 en el host, y la red `datos` es `internal: true`.

Si una falla, la otra sigue protegiendo. Se comprueba en `docs/despliegue.md` (pruebas de aislamiento).

## 5. Limitación conocida de esta versión

Las tres capas (proxy, api, db) se segmentan con redes Docker dentro de **una sola instancia**; la VPC tiene una subred privada, pero hoy no aloja recursos. Esto es una decisión de costo (RNF de costo) y deja un único punto de fallo. Mover la base a la subred privada (otra instancia o RDS) requeriría un ADR nuevo.