# Despliegue en AWS

- **Región:** ⟦us-east-1 | us-east-2⟧ (zona ⟦…a⟧)
- **Fecha del despliegue:** ⟦AAAA-MM-DD⟧
- **Recursos:** votou-vpc, sg-votou-web, votou-web (t3.micro)
- **Estado actual:** detenida (la IP pública cambia cada vez que se enciende)

## Arquitectura de despliegue
![](arquitectura/despliegue.png)

Una VPC (`10.0.0.0/16`) con una subred pública y una privada. La instancia `votou-web`
está en la subred pública y ejecuta con Docker Compose tres contenedores: `proxy`
(Nginx, único puerto publicado), `api` (Node.js) y `db` (PostgreSQL 17). El detalle de
rutas y reglas está en [red.md](arquitectura/red.md).

## Grupo de seguridad
| Tipo | Puerto | Origen | Justificación |
|---|---|---|---|
| HTTP | 80 | 0.0.0.0/0 | Los votantes llegan al sistema desde cualquier lugar; es el único puerto de la aplicación |
| SSH | 22 | IP del administrador (/32) | Solo el equipo administra el servidor; abrirlo a todo internet invita a ataques de fuerza bruta |

No hay reglas para 3000 (API) ni 5432 (base de datos): sin regla, esos puertos no existen para internet.

## Prueba de aislamiento
| Prueba | Resultado esperado | Resultado obtenido | Captura |
|---|---|---|---|
| curl http://IP/api/health | 200 OK | ⟦…⟧ | ![](despliegue/prueba-health.png) |
| curl IP:3000 | timeout | ⟦…⟧ | ![](despliegue/prueba-3000.png) |
| Test-NetConnection IP -Port 5432 | False | ⟦…⟧ | ![](despliegue/prueba-5432.png) |

Hay dos barreras independientes: el grupo de seguridad no abre 3000 ni 5432, y Docker
tampoco los publica en el host.

## Evidencia
- Resource map de la VPC: ![](despliegue/resource-map.png)
- docker compose ps: ![](despliegue/compose-ps.png)
- Instancia detenida: ![](despliegue/stopped.png)

## Costo
Estimación mensual (precios on-demand; confirmar en la calculadora de AWS):

| Concepto | Encendida 24/7 | Detenida |
|---|---|---|
| EC2 t3.micro (~730 h) | ⟦horas × precio/h⟧ | 7.59 USD |
| IPv4 pública (~730 h) | ⟦horas × precio/h⟧ | 3.65 USD (se libera al detener) |
| EBS gp3 10 GiB | ⟦10 × precio/GiB⟧ | ⟦0.80 USD⟧ (el disco se cobra aunque esté detenida) |
| **Total** | ⟦…⟧ | ⟦…⟧ |

Comparación con el RNF de costo (⟦RNF-n⟧: ⟦umbral⟧): ⟦cumple / no cumple, y por qué⟧.
Gasto acumulado de la cuenta (Billing → Bills): ⟦…⟧.