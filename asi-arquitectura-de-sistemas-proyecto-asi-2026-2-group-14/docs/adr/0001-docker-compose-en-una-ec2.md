# ADR 0001: Docker Compose sobre una sola instancia EC2

- **Estado:** aceptada
- **Fecha:** 2026-11-29

## Contexto
VotoU tiene tres componentes (proxy, API y base de datos). El equipo son cuatro
estudiantes con una cuenta de AWS de presupuesto limitado, y la instancia debe poder
detenerse entre sesiones de trabajo sin perder el despliegue.

## Decisión
Ejecutar los tres componentes con Docker Compose en una instancia EC2 t3.micro dentro de
`votou-vpc`, en la subred pública.

## Alternativas descartadas
- **ECS Fargate con balanceador de carga:** el balanceador y las tareas cobran por hora aunque no haya tráfico, y no se pueden "detener" como una instancia. Compromete RNF-07.
- **EKS (Kubernetes):** el plano de control cobra por hora y su complejidad no se justifica para tres contenedores.
- **Una EC2 por componente:** multiplica el costo y la administración sin una mejora medible en RNF-01 ni RNF-02 con 150 a 300 usuarios.

## RNF que la justifica
- **RNF-07 (costo ≤ 25 USD/mes):** una t3.micro con 10 GiB gp3 y una IPv4 pública cuesta unos 12 USD/mes encendida todo el mes (estimación de la calculadora de AWS) y casi nada detenida.
- **RNF-06 (despliegue ≤ 5 min):** `docker compose up -d --build` reproduce el stack completo.

## Consecuencias
La instancia es un único punto de falla y los datos viven en un volumen del mismo
servidor. Esto limita RNF-03 (disponibilidad ≥ 99.5 %) y RNF-08 (RTO ≤ 10 min, RPO ≤ 5 min):
- Un reinicio de contenedor o de instancia conserva los datos (el volumen persiste).
- La pérdida del disco o de la zona de disponibilidad no tiene respaldo fuera del volumen, por lo que RNF-08 no está cubierto en ese escenario. Se registra como deuda técnica.

## Evento de reversión
Se reemplaza por una arquitectura en al menos dos zonas (balanceador, varias instancias y
base de datos gestionada) cuando ocurra alguno de estos eventos:
- la prueba de carga incumple RNF-01 o RNF-02 con esta instancia;
- el RNF-03 o el RNF-08 pasen a ser requisito de aceptación en el escenario de pérdida de disco o de zona.