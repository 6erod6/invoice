Container assets for packaging FastAPI services.

Files:
- Dockerfile.fastapi: Generic runtime image for FastAPI apps structured as app/main.py with requirements.txt.
- build-fastapi-image.sh: Helper script that builds a Podman image using Dockerfile.fastapi.
- alembic/: Shared startup assets for running Alembic before app launch.
	- alembic/start-fastapi.py: Starts app after running Alembic migrations.

FastAPI image usage:
- Export token: `export DOCKER_HUB_TOKEN=<your-token>`
- Optional username override: `export DOCKER_HUB_USERNAME=<your-username>`
- Optional registry override: `export DHI_REGISTRY=dhi.io`
- `./docker/build-fastapi-image.sh`
- `./docker/build-fastapi-image.sh services/auth-service invoice-auth-service:v1`

FastAPI image startup behavior:
- The image packages service Alembic files plus `docker/alembic/start-fastapi.py`.
- On container startup, `start-fastapi.py` runs Alembic before Uvicorn.
- Optional controls:
	- `RUN_ALEMBIC_ON_STARTUP=0` to skip startup migration.
	- `ALEMBIC_STARTUP_COMMAND="upgrade head"` (or another Alembic command) to override startup command.
	- `APP_HOST` and `APP_PORT` to override Uvicorn bind settings.

To deploy to Kubernetes:
1. Build the app image.
2. Tag and push to your registry.
3. Update your Kubernetes deployment image reference to the pushed tag.
