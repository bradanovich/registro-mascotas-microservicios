# Arquitectura del sistema - Registro de Mascotas

Diagramas de arquitectura y de flujos de comunicacion del sistema de microservicios.
La version editable esta en [`arquitectura.drawio`](./arquitectura.drawio) (abrir con
[draw.io](https://app.diagrams.net) / diagrams.net). Las versiones Mermaid se renderizan
directamente en GitHub.

## 1. Arquitectura general

![Arquitectura general](./arquitectura-general.svg)

```mermaid
flowchart LR
    C[Cliente / Postman / Swagger] -->|HTTP REST| GW[API Gateway :8080]
    GW -->|descubrimiento lb://| EU[Eureka Server :8761]
    GW --> U[Usuarios MS :8081]
    GW --> M[Mascotas MS :8082]
    GW --> S[Salud MS :8083]
    GW --> CI[Citas MS :8084]
    GW --> R[Recordatorios MS :8085]

    U -->|JDBC| DB[(MySQL 8.4)]
    M -->|JDBC| DB
    S -->|JDBC| DB
    CI -->|JDBC| DB
    R -->|JDBC| DB

    M -.->|OpenFeign valida dueno| U
    S -.->|OpenFeign valida mascota| M
    CI -.->|OpenFeign valida mascota| M
    R -.->|OpenFeign valida mascota| M
```

## 2. Flujos de comunicacion y tecnologias cloud

![Flujos y tecnologias cloud](./flujos-cloud.svg)

```mermaid
flowchart LR
    subgraph EC2["AWS EC2 t2.large - Docker Swarm (overlay network)"]
        MS[Spring Boot MS]
        SQL[(MySQL 8.4)]
        MS -->|JDBC / Hibernate| SQL
    end
    MS -->|AWS SDK SQS SendMessage HTTPS| Q[[Amazon SQS]]
    Q -->|Event source mapping poll| L[AWS Lambda FaaS]
    L -->|PutItem| D[(Amazon DynamoDB eventos-mascotas)]
    L -.->|logs| CW[CloudWatch]

    GHA[GitHub Actions CI/CD] -.->|pull/push imagenes| ECR[Amazon ECR]
    GHA -.->|docker stack deploy SSH| EC2
```

## Detalle de tecnologias por capa

| Capa | Tecnologia | Rol |
|---|---|---|
| Entrada | Spring Cloud Gateway | Punto unico de entrada, rutas `lb://`, JWT |
| Descubrimiento | Netflix Eureka + LoadBalancer | Registro y balanceo de servicios |
| Negocio | Spring Boot + Spring Data JPA | 5 microservicios en capas controller/service/repository/model |
| Persistencia | MySQL 8.4 + Hibernate | 5 esquemas relacionales (uno por microservicio) |
| Comunicacion MS | OpenFeign + Resilience4j | Validaciones REST y circuit breaker |
| Mensajeria | Amazon SQS | Colas `mascotas-cola`, `citas-cola`, `recordatorios-cola` |
| Serverless (FaaS) | AWS Lambda (Python 3.15) | Consume colas y persiste eventos |
| NoSQL | Amazon DynamoDB | Tabla `eventos-mascotas` (trazabilidad de eventos) |
| Observabilidad | Amazon CloudWatch | Logs y metricas |
| Contenedores | Docker + Docker Swarm | Orquestacion, replicas y balanceo |
| CI/CD | GitHub Actions | Build, test, imagenes y despliegue |

## Paginas del archivo `.drawio`

1. **Arquitectura general**: microservicios, gateway, Eureka, MySQL y comunicacion Feign.
2. **Flujos y tecnologias cloud**: EC2/Swarm, SQS, Lambda, DynamoDB, CloudWatch, ECR y GitHub Actions.
