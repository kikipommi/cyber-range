#!/usr/bin/env python3
# VULN (Elemento 12 - DoS): servidor de un solo hilo que bloquea por conexion; cae ante carga.
import socket,time
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
s.bind(("0.0.0.0",7000)); s.listen(50)
while True:
    c,_=s.accept()
    data=c.recv(1024)          # procesamiento lento, sin timeout ni concurrencia
    time.sleep(5)
    c.sendall(b"OK\n"); c.close()
