from django.db import models


class SystemLog(models.Model):
    timestamp = models.DateTimeField()
    cpu_percent = models.FloatField()
    ram_percent = models.FloatField()
    disk_percent = models.FloatField()
    uptime_seconds = models.BigIntegerField()
    process_count = models.IntegerField()
    hostname = models.CharField(max_length=200, blank=True, null=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-timestamp']

    def __str__(self):
        return f"{self.hostname or 'host'} @ {self.timestamp} cpu={self.cpu_percent}%"
