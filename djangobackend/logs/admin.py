from django.contrib import admin
from .models import SystemLog


@admin.register(SystemLog)
class SystemLogAdmin(admin.ModelAdmin):
    list_display = ('timestamp', 'hostname', 'cpu_percent', 'ram_percent', 'disk_percent', 'process_count')
    list_filter = ('hostname',)
    search_fields = ('hostname',)
