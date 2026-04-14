import os
import shlex
import subprocess


def main() -> None:
    run_alembic = os.getenv("RUN_ALEMBIC_ON_STARTUP", "1") == "1"
    alembic_cmd = os.getenv("ALEMBIC_STARTUP_COMMAND", "upgrade head")
    app_host = os.getenv("APP_HOST", "0.0.0.0")
    app_port = os.getenv("APP_PORT", "8000")

    os.chdir("/app")

    if run_alembic:
        print(f"Running Alembic before API startup: {alembic_cmd}", flush=True)
        subprocess.run(["python", "-m", "alembic", *shlex.split(alembic_cmd)], check=True)

    os.execvp(
        "python",
        ["python", "-m", "uvicorn", "app.main:app", "--host", app_host, "--port", app_port],
    )


if __name__ == "__main__":
    main()
