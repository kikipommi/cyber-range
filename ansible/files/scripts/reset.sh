#!/bin/bash
# Procedimiento de reseteo del range (ejecutar en el host anfitrion).
# Restaura el estado limpio tras una sesion de pentest.
set -e
echo "[*] Reiniciando nodos a snapshot 'limpio'..."
VBoxManage snapshot "range-linux-nexora" restore limpio 2>/dev/null || echo "crea el snapshot 'limpio' primero"
VBoxManage snapshot "range-windows-nexora" restore limpio 2>/dev/null || true
echo "[*] Listo. Arranca con: vagrant up"
