# Windows System Health Monitoring

This project collects Windows system metrics via a PowerShell script, sends them to a FastAPI gateway, which validates and forwards to a Django backend that stores the data and exposes an admin dashboard.

Components:
- `scripts/collect_and_send.ps1` — PowerShell collector and sender.
- `scripts/schedule_task.ps1` — Example to register a Task Scheduler job to run every 5 minutes.
- `fastapi_gateway/main.py` — FastAPI microservice that validates input and forwards to Django.
- `djangobackend/` — Django project `monitoring_backend` with app `logs` storing metrics and an admin UI.

Quickstart:

1. Install dependencies (recommend a virtualenv):

```powershell
python -m venv .venv; .\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

2. Start Django backend (runs on port 8001):

```powershell
cd djangobackend
python manage.py migrate
python manage.py runserver 0.0.0.0:8001
```

3. Start FastAPI gateway (runs on port 8000):

```powershell
cd ..\fastapi_gateway
uvicorn main:app --host 0.0.0.0 --port 8000
```

4. Optionally register the scheduled task to run the PowerShell script every 5 minutes (see `scripts/schedule_task.ps1`).

Notes:
- Configure `FASTAPI_FORWARD_URL` in `fastapi_gateway/main.py` or use environment variable to point to the Django backend API.
- This scaffold uses sqlite3 for simplicity. For production, switch to a production-ready DB and secure the endpoints (authentication).
 - Configure `FASTAPI_FORWARD_URL` in `fastapi_gateway/main.py` or use environment variable to point to the Django backend API.
 - Authentication: set a shared secret environment variable `GATEWAY_SECRET` on both services. Example:

```powershell
# set env var for current process (PowerShell)
$env:GATEWAY_SECRET = 'a-very-long-secret'

# start Django and uvicorn with the same secret in their environments
.\.venv\Scripts\python.exe manage.py runserver 0.0.0.0:8001
.\.venv\Scripts\python.exe -m uvicorn main:app --host 0.0.0.0 --port 8000
```

FastAPI will forward the `X-GATEWAY-SECRET` header to Django and Django will reject requests without the correct secret.

NSSM service (recommended for Windows)

I included a helper script to register the FastAPI gateway as a Windows service using NSSM:

- `scripts/install_nssm_and_register_fastapi_service.ps1`

Usage (run as Administrator):

```powershell
# adjust vars if needed
$ServiceName = 'SysHealthFastAPI'
$VenvPath = 'C:\Users\Lenovo\OneDrive\Documents\KartikeyProject\.venv'
$AppDir = 'C:\Users\Lenovo\OneDrive\Documents\KartikeyProject\fastapi_gateway'
$GatewaySecret = 'replace-with-a-long-secret'

Set-Location 'C:\Users\Lenovo\OneDrive\Documents\KartikeyProject\scripts'
.\install_nssm_and_register_fastapi_service.ps1 -ServiceName $ServiceName -VenvPath $VenvPath -AppDir $AppDir -GatewaySecret $GatewaySecret
```

This script will:
- Download NSSM if not present.
- Install a Windows service that runs the venv Python with `-m uvicorn main:app` from the `fastapi_gateway` folder.
- Configure environment variables (`GATEWAY_SECRET`, `FASTAPI_FORWARD_URL`) for the service.
- Redirect stdout/stderr to `fastapi_gateway\logs\stdout.log` and `stderr.log`.

To remove the service later:

```powershell
# run as Administrator
nssm remove SysHealthFastAPI confirm
```

Django NSSM service

I also added a script to run the Django ASGI app as a Windows service using NSSM:

- `scripts/install_nssm_and_register_django_service.ps1`

Usage (run as Administrator):

```powershell
# adjust vars if needed
$ServiceName = 'SysHealthDjango'
$VenvPath = 'C:\Users\Lenovo\OneDrive\Documents\KartikeyProject\.venv'
$AppDir = 'C:\Users\Lenovo\OneDrive\Documents\KartikeyProject\djangobackend'
$DjangoSecretKey = 'replace-with-a-long-secret'

Set-Location 'C:\Users\Lenovo\OneDrive\Documents\KartikeyProject\scripts'
.\install_nssm_and_register_django_service.ps1 -ServiceName $ServiceName -VenvPath $VenvPath -AppDir $AppDir -DjangoSecretKey $DjangoSecretKey
```

This registers a service that runs `python -m uvicorn monitoring_backend.asgi:application` and redirects logs to `djangobackend\logs`.


