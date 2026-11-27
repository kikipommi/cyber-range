# VULN (Elemento 11 - PowerShell inseguro): script ejecutable por todos, corre tarea como SYSTEM.
# Credencial en texto plano dentro del script (Elemento 7).
$cred = "nexora\svc_backup:Backup#2024"
Write-Output "Respaldando con $cred"
Copy-Item C:\inetpub\* C:\backups\ -Recurse -ErrorAction SilentlyContinue
