# Docker Swarm - Guia de operacion (IE12, IE16, IE17)

Esta guia describe como levantar el cluster **Docker Swarm**, desplegar los
microservicios con `docker-stack.yml` y demostrar la **escalabilidad** por replicas.

## Componentes

| Archivo | Proposito |
|---|---|
| `docker-stack.yml` | Definicion del stack compatible con Swarm (replicas, redes overlay, recursos) |
| `.env.example` | Variables (clave MySQL, registro de imagenes, URLs SQS) |
| `swarm-init.sh` | Inicializa el nodo manager y muestra tokens |
| `swarm-join-worker.sh` | Une un nodo worker al cluster |
| `deploy-stack.sh` | (Opcional build/push) + `docker stack deploy` |
| `escalar.sh` | Ajusta el numero de replicas de un servicio |
| `load-test.sh` | Genera carga y muestra distribucion de tareas |

## Nodo manager (EC2 existente)

Instancia actual:

- Nombre: **8GB** · Tipo: **t2.large**
- IP publica: **13.216.249.179** · IP privada: **172.31.46.170**
- Key pair: **javakey** · Security Group: **launch-wizard-1**

### 1. Conectarse a la instancia

Por SSH (con la llave privada `javakey.pem`):

```bash
ssh -i javakey.pem ec2-user@13.216.249.179
```

> Si no es Amazon Linux, el usuario puede ser `ubuntu`. Tambien puedes usar
> **EC2 Instance Connect** o **Session Manager** desde la consola AWS.

### 2. Instalar Docker y inicializar el Swarm

```bash
sudo bash deploy/swarm-init.sh
```

Guarda el **token de worker** que imprime el comando. Verifica con:

```bash
docker node ls
```

### 3. Construir y desplegar

```bash
cp deploy/.env.example deploy/.env   # edita la contrasena
BUILD=1 sudo -E bash deploy/deploy-stack.sh
```

Esto construye las 7 imagenes, las publica (si hay registro configurado) y despliega
el stack `mascotas` con redes overlay `frontend`/`backend`, MySQL fijo en el manager
y **2 replicas** para gateway y microservicios.

Ver estado:

```bash
docker stack services mascotas
docker stack ps mascotas
curl http://localhost:8080/mascotas-app/mascotas
```

## Nodo worker (para cumplir manager + worker)

Docker Swarm no permite que un nodo se una a si mismo, por lo que el requisito de
**manager + worker** requiere una segunda maquina. Opciones:

1. **Crear una segunda instancia EC2** (misma VPC, ej. `t3.small`) como worker.
2. Usar una VM local (VirtualBox) o un servidor/VPS externo con Docker.

En el worker:

```bash
sudo bash deploy/swarm-join-worker.sh 13.216.249.179 <TOKEN_WORKER>
```

Luego, de vuelta en el manager:

```bash
docker node ls
# Deberias ver 1 manager (Leader) y al menos 1 worker Ready/Active
```

## Escalabilidad por replicas (IE17)

Escalar un servicio:

```bash
sudo bash deploy/escalar.sh gateway 5
sudo bash deploy/escalar.sh mascotas 4
```

Generar carga y observar distribucion entre replicas y nodos:

```bash
sudo bash deploy/load-test.sh http://localhost:8080/mascotas-app/mascotas 2000 50
docker stack services mascotas
docker service ps mascotas_gateway
```

## Evidencia sugerida para la entrega

- Salida de `docker node ls` mostrando manager y worker.
- Salida de `docker stack services mascotas` con las replicas.
- `docker service ps` mostrando tareas repartidas entre nodos.
- Resultado de `load-test.sh` antes y despues de escalar.
- Captura de `docker service scale` cambiando el numero de replicas.

## Notas

- En Swarm **no** se usa `container_name`; por eso el despliegue se hace con
  `docker-stack.yml` (no con `docker-compose.yml`).
- MySQL corre con volumen persistente en el manager; para produccion se
  recomendaria un servicio gestionado (RDS), pero para el alcance academico el
  contenedor es suficiente.
- Para que los microservicios publiquen en SQS, el contenedor debe tener
  credenciales (instance profile del EC2 o variables `AWS_ACCESS_KEY_ID`,
  `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`).
