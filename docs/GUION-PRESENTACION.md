# Guion de presentacion en video - Registro de Mascotas

**Duracion objetivo:** 9 a 10 minutos (minimo exigido: 5).
**Integrantes:** Xaviera Bradanovich · Krishna Aranguiz · Ossmar Herrera.
**Formato:** video con diapositivas/diagramas intercalados con demostracion en vivo.
**Herramientas a tener abiertas:** navegador con la consola AWS, Postman, terminal (PowerShell),
`arquitectura.drawio` o los SVG, y el codigo en VS Code.

> Consejo de grabacion: hablen con calma, usen lenguaje tecnico pero explicando las
> siglas la primera vez, y mantengan el hilo: **arquitectura -> codigo -> persistencia ->
> contenedores -> orquestacion -> CI/CD -> serverless -> cierre**.

---

## 0:00 - 0:50 | Introduccion (Ossmar)

"Buenos dias. Somos Xaviera, Krishna y Ossmar, y vamos a presentar el proyecto
**Registro de Mascotas**, desarrollado para Duoc UC.

El sistema permite **registrar usuarios y mascotas**, administrar su **salud** (fichas
clinicas, controles, vacunas y desparasitaciones), gestionar **citas veterinarias** y
crear **recordatorios**. Lo construimos con una **arquitectura de microservicios** sobre
**Spring Boot y Spring Cloud**, desplegada en **AWS** con **Docker Swarm** e integrada con
un componente **serverless (FaaS)** usando **SQS, Lambda y DynamoDB**.

A lo largo del video vamos a recorrer los 19 criterios de la rubrica en orden, mostrando
la arquitectura, el codigo, las pruebas, la contenerizacion, el pipeline CI/CD y la
escalabilidad en la nube."

**En pantalla:** portada con el nombre del proyecto y los integrantes.

---

## 0:50 - 2:10 | Arquitectura general y flujos (Xaviera) — IE1, IE2

"Partamos por la **arquitectura** (IE1). El sistema tiene **siete componentes**:

- Un **API Gateway** en el puerto 8080, que es el punto de entrada unico.
- Un **Eureka Server** en el puerto 8761 para el **descubrimiento de servicios**.
- Cinco **microservicios de negocio**: Usuarios (8081), Mascotas (8082), Salud (8083),
  Citas (8084) y Recordatorios (8085).
- Una base **MySQL** con cinco esquemas, uno por microservicio.

El **cliente** (Postman o Swagger) llama solo al **Gateway**. El Gateway consulta a
**Eureka** y enruta con `lb://`, es decir, usando el **nombre logico** del servicio y
**balanceo de carga**. Los microservicios se comunican entre si con **OpenFeign** para
validaciones, por ejemplo Mascotas valida que el dueno exista en Usuarios, y Citas,
Salud y Recordatorios validan que la mascota exista en Mascotas. Ademas usamos
**Circuit Breaker con Resilience4j** para tolerar fallos.

Sobre los **flujos y tecnologias cloud** (IE2): cada servicio persiste por **JDBC sobre
MySQL**; al crear entidades, publica un **evento en una cola de Amazon SQS**; una
**Lambda** consume la cola y guarda el evento en **DynamoDB**; y todo queda registrado en
**CloudWatch**. Las imagenes se construyen y despliegan con **GitHub Actions**."

**En pantalla:** `docs/arquitectura.drawio` (pagina 1) y luego (pagina 2) flujos cloud.
Señalar con el puntero cada caja mientras se nombra.

---

## 2:10 - 3:40 | Arquitectura interna y API REST (Krishna) — IE3, IE4

"Dentro de cada microservicio seguimos una **arquitectura en capas** (IE3):
**controller**, **service**, **repository** y **model**, usando **inyeccion de
dependencias** de Spring, con DTOs, configuracion de Swagger y validaciones con Jakarta
Validation. Esto se ve, por ejemplo, en `RecordatoriosController`, `RecordatoriosService`
y `RecordatoriosRepository`.

Los **endpoints son RESTful** (IE4) y estan agrupados por recurso. Mostremos con Postman
un CRUD completo de mascotas a traves del Gateway."

**En pantalla / demo:** en Postman
1. `POST {{baseUrl}}/mascotas-app/mascotas` -> crea mascota (201).
2. `GET  {{baseUrl}}/mascotas-app/mascotas` -> lista.
3. `GET  {{baseUrl}}/mascotas-app/mascotas/1` -> obtiene por id.
4. `PUT` y `DELETE` -> actualiza y elimina.
5. Mostrar un `GET` a un id inexistente -> **404** (manejo de errores).

"Como ven, usamos codigos HTTP correctos: 200, 201, 204, 400 y 404, y ademas manejamos
escenarios de error, no solo el camino feliz."

---

## 3:40 - 5:00 | Persistencia con JPA, CRUD y Maven (Ossmar) — IE5, IE6, IE7, IE8, IE9

"En **persistencia** (IE6), cada microservicio se conecta a **MySQL** con
**Spring Data JPA** e **Hibernate**, declarando la dependencia `mysql-connector-j` en el
`pom.xml` y configurando el datasource por variables de entorno.

Con las **anotaciones JPA** (IE8) mapeamos entidades y relaciones. Por ejemplo, en Salud
existe una relacion real **`@OneToMany`** de `FichaClinica` a `Control` y **`@ManyToOne`**
en sentido inverso, dentro del mismo microservicio y la misma base de datos.

Implementamos el **CRUD completo** (IE7): entidades, repositorios `JpaRepository` y
controladores para todos los recursos.

Todo se compila y empaqueta con **Maven** (IE9) usando el **wrapper**:

```bash
./mvnw clean verify
./mvnw clean package    # genera el .jar en target/
```

Esto lo evidenciamos tambien en las **pruebas con Postman** (IE5), donde probamos los
microservicios y sus respuestas."

**En pantalla:** mostrar el `application.yml`, la entidad con `@OneToMany/@ManyToOne`,
y la terminal ejecutando `./mvnw clean package` con **BUILD SUCCESS**.

---

## 5:00 - 5:30 | Control de versiones (Xaviera) — IE10

"El proyecto esta versionado en **Git** y alojado en **GitHub**. Usamos una estructura de
ramas **`main`**, **`develop`** y ramas **`feature/`** por funcionalidad, integrando por
**Pull Request**, con **mensajes de commit descriptivos** (por ejemplo
`feat: implementar microservicio citas`). Esto nos dio trazabilidad de todo el desarrollo."

**En pantalla:** GitHub con las ramas y el historial de commits.

---

## 5:30 - 6:30 | Contenedores: Dockerfile y Compose (Krishna) — IE11, IE12

"Para **contenedorizar** (IE11), cada microservicio tiene un **Dockerfile multi-stage**:
una etapa de build con Maven que compila y empaqueta, y una etapa final sobre una imagen
**JRE ligera** que solo copia el `.jar`. Asi las imagenes son **mas pequenas y seguras**,
siguiendo buenas practicas.

Para levantar el conjunto (IE12) usamos **Docker Compose**, que define **MySQL, Eureka,
Gateway y los cinco microservicios**, con redes y un volumen para la base de datos. Pero
como el requirement pide compatibilidad con **Docker Swarm**, mantenemos un archivo
**`docker-stack.yml`** especifico con **replicas, redes overlay y recursos**."

**En pantalla:** mostrar un `Dockerfile` y luego `docker-stack.yml` resaltando `deploy`,
`replicas` y `networks` overlay.

---

## 6:30 - 7:30 | Docker Swarm y escalabilidad (Ossmar) — IE16, IE17

"Desplegamos en un **cluster Docker Swarm** (IE16) sobre una instancia **EC2 t2.large**.
El nodo **manager** inicializa el cluster con `docker swarm init`; un nodo **worker** se
une con `docker swarm join` usando el token. Los servicios se despliegan distribuidos
desde `docker-stack.yml` con `docker stack deploy`.

Sobre **escalabilidad** (IE17): ajustamos el **numero de replicas** según la carga. Por
ejemplo, subimos el Gateway a 5 replicas y generamos carga con una herramienta de
benchmark; Swarm **distribuye las tareas entre los nodos y balancea** las peticiones.
El comando es:

```bash
docker service scale mascotas_gateway=5
docker stack services mascotas
```

**En pantalla:** `docker node ls` (manager + worker), `docker stack services` con las
replicas y `docker service ps` mostrando tareas en distintos nodos; luego `escalar.sh`
y `load-test.sh`.

---

## 7:30 - 8:30 | Pipeline CI/CD (Xaviera) — IE13, IE14, IE15

"El pipeline esta en **GitHub Actions** (IE13). En cada push a `main` o `develop`,
dispara cuatro etapas:

1. **build-test**: compila y testea los siete servicios con Maven (matrix).
2. **build-images**: construye las imagenes Docker y las publica en un registro con
   **tag igual al SHA del commit**, lo que da **trazabilidad**.
3. **provision-cloud**: etapa que **configura los servicios cloud** (IE14): crea las
   colas **SQS**, la tabla **DynamoDB** y actualiza/configura las **Lambdas**.
4. **deploy-swarm**: por **SSH** al manager ejecuta `docker stack deploy` y deja los
   microservicios **funcionales en la nube** (IE15).

Todo queda versionado y reproducible."

**En pantalla:** GitHub → Actions, run en verde con los 4 jobs; y en AWS las colas/la
tabla/Las Lambdas creadas.

---

## 8:30 - 9:30 | Componente FaaS / Serverless (Krishna) — IE18

"Finalmente, el componente **FaaS** (IE18). La arquitectura es **basada en colas**:
cuando un microservicio crea una mascota, una cita o un recordatorio, publica un **evento**
en su cola **SQS** mediante el **AWS SDK**. Cada cola tiene un **event source mapping**
que dispara una **Lambda** de forma **automatica y escalable**.

La Lambda procesa el lote de mensajes y **persiste el evento en DynamoDB**
(`eventos-mascotas`), dejando **trazabilidad** y habilitando procesos posteriores como
notificaciones. Todo es **serverless**: no administramos servidores para esta parte, y se
**escala automaticamente** con la carga de eventos. CloudWatch centraliza los logs y
metricas.

Hagamos una prueba rapida: enviamos un mensaje a `mascotas-cola`, la Lambda se dispara y
el evento aparece en DynamoDB."

**En pantalla / demo:** enviar el mensaje con AWS CLI ya preparado y mostrar el scan de
DynamoDB con el nuevo evento, o el log de la Lambda en CloudWatch.

---

## 9:30 - 10:00 | Cierre (los tres)

**Ossmar:** "En resumen, construimos un sistema de microservicios en capas con Spring Boot
y Spring Cloud, con descubrimiento, gateway y comunicacion por Feign."

**Krishna:** "con persistencia relacional en MySQL usando JPA e Hibernate, contenedores
optimizados y un componente serverless basado en colas con SQS, Lambda y DynamoDB."

**Xaviera:** "y lo desplegamos en un cluster Docker Swarm en AWS, con escalabilidad por
replicas y un pipeline CI/CD automatizado en GitHub Actions. Con esto cubrimos los 19
criterios de la evaluacion. Muchas gracias."

**En pantalla:** diapositiva de cierre con el stack completo y el repositorio de GitHub.

---

### Reparto de tiempos (resumen)

| Minuto | Tema | Integrante | Criterios |
|---|---|---|---|
| 0:00 | Introduccion | Ossmar | - |
| 0:50 | Arquitectura y flujos | Xaviera | IE1, IE2 |
| 2:10 | Capas y REST (demo) | Krishna | IE3, IE4 |
| 3:40 | JPA, CRUD, Maven | Ossmar | IE5-IE9 |
| 5:00 | Git | Xaviera | IE10 |
| 5:30 | Docker y Compose | Krishna | IE11, IE12 |
| 6:30 | Swarm y escalabilidad | Ossmar | IE16, IE17 |
| 7:30 | CI/CD | Xaviera | IE13, IE14, IE15 |
| 8:30 | FaaS serverless | Krishna | IE18 |
| 9:30 | Cierre | Todos | IE19 |

### Posibles preguntas del jurado

- **Por que microservicios y no monolito:** escalabilidad independiente, despliegue
  aislado y equipos autonomos; trade-off: mayor complejidad operativa, que resolvemos con
  Eureka, Gateway y CI/CD.
- **Por que DynamoDB y no MySQL para los eventos:** los eventos son datos semiestructurados
  de alta escritura y esquema flexible; DynamoDB escala horizontalmente sin administracion.
- **Que pasa si cae un servicio:** OpenFeign + Resilience4j (Circuit Breaker) evita que una
  caida se propague; el Gateway y el balanceo de Eureka redirigen a instancias disponibles.
- **Como se evita duplicar eventos en FaaS:** SQS garantiza entrega al menos una vez; el
  `eventoId` con UUID permite idempotencia y trazabilidad.
