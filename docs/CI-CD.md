# Pipeline CI/CD (IE13, IE14, IE15)

El pipeline esta definido en [`.github/workflows/ci-cd.yml`](../.github/workflows/ci-cd.yml)
y se ejecuta con **GitHub Actions** en cada push a `main`/`develop` y en Pull Requests.

## Etapas

| Etapa | Job | Que hace | Criterio |
|---|---|---|---|
| Integracion continua | `build-test` | Compila y ejecuta `mvn clean verify` de los 7 servicios (matrix) | IE9, IE13 |
| Imagenes | `build-images` | Construye y publica imagenes en GHCR con tag = SHA del commit | IE11, IE13 |
| Provision cloud | `provision-cloud` | Crea colas SQS, tabla DynamoDB y despliega/configura las Lambdas | IE14, IE18 |
| Despliegue | `deploy-swarm` | `docker stack deploy` por SSH al manager del Swarm | IE13, IE15 |

La **trazabilidad** se garantiza porque cada imagen se etiqueta con el **SHA del commit**
(`IMAGE_TAG=${{ github.sha }}`) y con `latest`, y porque los artefactos `.jar` se suben como
artefactos del run.

## Secrets requeridos

Configurar en **Settings > Secrets and variables > Actions**:

| Secret | Descripcion |
|---|---|
| `AWS_ACCESS_KEY_ID` | Credencial temporal de AWS Academy (se refresca por sesion) |
| `AWS_SECRET_ACCESS_KEY` | Credencial temporal de AWS Academy |
| `AWS_SESSION_TOKEN` | Token de sesion de AWS Academy |
| `AWS_REGION` | `us-east-1` |
| `SSH_HOST` | `13.216.249.179` (IP del manager EC2) |
| `SSH_USER` | Usuario SSH (`ec2-user`/`ubuntu`) |
| `SSH_KEY` | Contenido de la llave privada (`javakey.pem`) |
| `SSH_PORT` | `22` (opcional) |
| `GHCR_TOKEN` | PAT con `write:packages` (necesario si las imagenes son privadas) |

> Las credenciales de AWS Academy Learner Lab **caducan** (~3-4h). Si el job
> `provision-cloud` falla por credenciales, actualiza los secrets `AWS_*` al
> iniciar una nueva sesion del laboratorio.

## Como se ejecuta (evidencia)

1. `git push` a `main` (o ejecutar el workflow manualmente con **Run workflow**).
2. En GitHub: pestana **Actions** → run verde con los 4 jobs.
3. Captura de: `build-test` (BUILD SUCCESS), `build-images` (imagenes en Packages),
   `provision-cloud` (colas/tabla/Lambda), `deploy-swarm` (servicios del stack).
4. En el EC2: `docker stack services mascotas` mostrando las replicas activas.

## Notas sobre la nube

- El destino de despliegue es el **cluster Docker Swarm** en la EC2 (IaaS), por lo que
  el pipeline cubre "desplegar microservicios en un entorno en la nube".
- La etapa `provision-cloud` cubre la creacion/actualizacion de **servicios cloud
  gestionados** (SQS, DynamoDB, Lambda), tal como pide el criterio IE14.
