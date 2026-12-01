# Requisitos No Funcionales (RNF) — VotoU

## 1. Tabla resumen de RNF

| ID | Atributo | Métrica | Umbral numérico | Condición de carga | Método de verificación |
|---|---|---|---|---|---|
| RNF-01 | Rendimiento (Latencia) | Tiempo de respuesta p95 del endpoint de votación / consulta | $\le 300\text{ ms}$ | Jornada electoral universitaria con $150$ usuarios concurrentes y $25\text{ req/s}$ | Prueba de carga con k6 / JMeter contra el proxy (`nginx`) y revisión de tiempos de respuesta |
| RNF-02 | Escalabilidad / Capacidad | Tasa de peticiones exitosas sin degradación crítica | $\ge 99\%$ de respuestas `2xx` bajo pico | Pico de $300$ usuarios concurrentes durante cierre de urnas ($3\text{ minutos}$) | Simulación de ráfaga en `tests/carga/` midiendo tasa de error HTTP (`5xx` / timeouts) |
| RNF-03 | Disponibilidad | Porcentaje de tiempo operativo del servicio web y API | $\ge 99.5\%$ en ventana de jornada electoral | Operación continua durante ventana activa de votación en EC2 | Monitoreo de `/api/health` y estado `healthy` de contenedores (`proxy`, `api`, `db`) |
| RNF-04 | Seguridad (Aislamiento de datos) | Exposición pública de puertos de base de datos / API directa | $0$ puertos públicos expuestos para PostgreSQL (`5432`) | Entorno desplegado en AWS EC2 (`us-east-2`) con reglas de red activas | Inspección de Inbound Rules del Security Group y escaneo/prueba de conexión externa al puerto `5432` |
| RNF-05 | Seguridad (Integridad y control de acceso) | Votos duplicados o emisiones no autorizadas rechazadas | $100\%$ de intentos duplicados o sin token rechazados (`401`/`403`/`409`) | Intentos concurrentes de doble voto con el mismo identificador estudiantil | Pruebas automatizadas de integración y concurrencia sobre endpoints de emisión de voto |
| RNF-06 | Mantenibilidad / Portabilidad | Tiempo de despliegue reproducible desde cero en entorno limpio | $\le 5\text{ minutos}$ para levantar stack completo (`proxy`, `api`, `db`) | Instancia Ubuntu limpia con Docker y `app.tgz` extraído en `~/votou` | Ejecución cronometrada de `docker compose up -d --build` y validación de `docker compose ps` + `/api/health` |
| RNF-07 | Costo operativo | Costo mensual estimado de infraestructura AWS del proyecto | $\le \$25\text{ USD/mes}$ (idealmente dentro de Free Tier / créditos académicos) | Instancia EC2 activa en `us-east-2` con almacenamiento y tráfico moderados de laboratorio | Revisión en AWS Billing & Cost Management y estimación de instancia + EBS + transferencia de datos |
| RNF-08 | Recuperación ante fallos (RTO / RPO) | Tiempo máximo de recuperación (RTO) y pérdida máxima de datos (RPO) | $\text{RTO} \le 10\text{ min}$ y $\text{RPO} \le 5\text{ min}$ | Caída del contenedor/instancia o fallo de base de datos durante operación | Simulacro de reinicio/recuperación de contenedores y restauración de respaldo/volumen de PostgreSQL |

---

## 2. Detalle por requisito no funcional

### RNF-01 — Latencia de respuesta
* **Atributo:** Rendimiento.
* **Métrica:** Latencia percentil 95 (`p95`) en milisegundos.
* **Umbral numérico:** $\le 300\text{ ms}$.
* **Condición de carga:** $150$ usuarios concurrentes sosteniendo $25\text{ req/s}$ en consultas de elecciones y registro de votos.
* **Verificación:** Ejecución de script de carga en `tests/carga/` y registro del `p95` resultante.

### RNF-02 — Tasa de éxito bajo concurrencia
* **Atributo:** Escalabilidad / Capacidad.
* **Métrica:** Porcentaje de peticiones HTTP exitosas (`< 500`) sobre el total enviado.
* **Umbral numérico:** $\ge 99\%$ de éxito.
* **Condición de carga:** Ráfaga de $300$ usuarios concurrentes durante $3\text{ minutos}$ en ventana pico.
* **Verificación:** Pruebas de carga en `tests/carga/` verificando código de estado HTTP y ausencia de agotamiento de conexiones en `api` o `db`.

### RNF-03 — Disponibilidad del servicio
* **Atributo:** Disponibilidad.
* **Métrica:** Porcentaje de disponibilidad efectiva del servicio (`uptime`).
* **Umbral numérico:** $\ge 99.5\%$ durante la jornada de votación.
* **Condición de carga:** Operación continua con tráfico normal y picos moderados sobre la instancia EC2.
* **Verificación:** Sondeo periódico de `/api/health` y revisión de `docker compose ps` (`healthy` en `api` y `db`, `Up` en `proxy`).

### RNF-04 — Aislamiento de red de la base de datos
* **Atributo:** Seguridad.
* **Métrica:** Cantidad de puertos de base de datos accesibles desde internet.
* **Umbral numérico:** $0$ puertos abiertos externamente para PostgreSQL (`5432`).
* **Condición de carga:** Despliegue activo en EC2 (`us-east-2`) con tráfico entrante legítimo solo por el puerto web configurado.
* **Verificación:** Revisión de reglas de entrada del Security Group en AWS y verificación de que el puerto `5432` no acepta conexiones desde fuera de la red interna/autorizada.

### RNF-05 — Unicidad del voto y control de acceso
* **Atributo:** Seguridad e integridad de datos.
* **Métrica:** Porcentaje de votos duplicados o no autorizados bloqueados correctamente.
* **Umbral numérico:** $100\%$ bloqueados.
* **Condición de carga:** Envíos simultáneos repetidos para el mismo votante y peticiones sin credenciales válidas.
* **Verificación:** Pruebas de API/integración verificando restricciones en lógica de negocio y base de datos.

### RNF-06 — Reproducibilidad del despliegue
* **Atributo:** Mantenibilidad / Portabilidad.
* **Métrica:** Tiempo total desde `docker compose up -d --build` hasta que `/api/health` responde `200 OK`.
* **Umbral numérico:** $\le 5\text{ minutos}$.
* **Condición de carga:** Entorno de despliegue con variables `.env` configuradas y red Docker inicializada.
* **Verificación:** Ejecución del flujo de despliegue en EC2 y comprobación de `200 OK` en `/api/health`.

### RNF-07 — Control de costo en la nube
* **Atributo:** Costo.
* **Métrica:** Gasto mensual acumulado/proyectado en AWS (USD).
* **Umbral numérico:** $\le \$25\text{ USD/mes}$.
* **Condición de carga:** Uso de laboratorio y pruebas funcionales/de carga del Hito 1–Hito 3 en la región `us-east-2`.
* **Verificación:** Consulta periódica en la consola de facturación de AWS (Billing / Cost Explorer) y detención de instancias cuando no se estén usando.

### RNF-08 — Recuperación ante fallos (RTO y RPO)
* **Atributo:** Recuperación / Resiliencia.
* **Métrica:** Recovery Time Objective (RTO) en minutos y Recovery Point Objective (RPO) en minutos.
* **Umbral numérico:** $\text{RTO} \le 10\text{ minutos}$ y $\text{RPO} \le 5\text{ minutos}$.
* **Condición de carga:** Fallo simulado del contenedor `api`/`db` o reinicio de instancia durante sesión activa.
* **Verificación:** Medición del tiempo para restaurar servicio saludable y comprobar consistencia de datos persistidos en el volumen/respaldo de PostgreSQL.