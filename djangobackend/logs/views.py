import json
import os
from django.http import JsonResponse, HttpResponseBadRequest
from django.views.decorators.csrf import csrf_exempt
from django.utils.dateparse import parse_datetime
from .models import SystemLog


@csrf_exempt
def create_log(request):
    if request.method != 'POST':
        return JsonResponse({'detail': 'Method not allowed'}, status=405)

    # Simple shared-secret authentication from gateway
    from django.conf import settings
    expected = os.environ.get('GATEWAY_SECRET') or getattr(settings, 'GATEWAY_SECRET', None)
    provided = request.META.get('HTTP_X_GATEWAY_SECRET')
    if expected:
        if not provided or provided != expected:
            return JsonResponse({'detail': 'Forbidden - invalid gateway secret'}, status=403)

    try:
        payload = json.loads(request.body.decode('utf-8'))
    except Exception:
        return HttpResponseBadRequest('Invalid JSON')

    # Basic validation
    try:
        ts = parse_datetime(payload.get('timestamp'))
        if ts is None:
            raise ValueError('Invalid timestamp')

        log = SystemLog(
            timestamp=ts,
            cpu_percent=float(payload.get('cpu_percent', 0)),
            ram_percent=float(payload.get('ram_percent', 0)),
            disk_percent=float(payload.get('disk_percent', 0)),
            uptime_seconds=int(payload.get('uptime_seconds', 0)),
            process_count=int(payload.get('process_count', 0)),
            hostname=payload.get('hostname')
        )
        log.save()

    except Exception as e:
        return HttpResponseBadRequest(f'Invalid payload: {e}')

    return JsonResponse({'status': 'stored', 'id': log.id}, status=201)
