#!/bin/bash
# VULN (Elemento 11 - Bash inseguro): corre por cron como root y es escribible por el grupo.
# Un usuario sin privilegios edita este script y escala a root.
tar -czf /var/backups/nexora-$(date +%F).tgz /var/www/nexora 2>/dev/null
