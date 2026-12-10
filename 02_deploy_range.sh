#!/bin/bash
# ======================================================================
# deploy_range.sh — Levanta el cyber range Nexora con Vagrant + Ansible.
# Uso:
#   ./02_deploy_range.sh local            -> solo red host-only 10.10.10.0/24
#   ./02_deploy_range.sh class wlp1s0     -> además puentea a la interfaz dada
#   ./02_deploy_range.sh class wlp1s0 win -> ...y limita a un solo nodo (linux|windows)
# Debe ejecutarse desde la raíz del repo (donde está el Vagrantfile).
# ======================================================================
set -e

MODE="${1:-local}"
IFACE="$2"
ONLY_NODE="$3"

if [ ! -f "Vagrantfile" ]; then
  echo "[!] Ejecuta este script desde la raíz del repo cyber-range (junto al Vagrantfile)."
  exit 1
fi

if [ "$MODE" = "class" ]; then
  if [ -z "$IFACE" ]; then
    echo "[!] Modo 'class' requiere la interfaz hacia el AP, ej: ./02_deploy_range.sh class wlp1s0"
    exit 1
  fi
  if ! ip link show "$IFACE" &>/dev/null; then
    echo "[!] La interfaz '$IFACE' no existe en este host. Interfaces disponibles:"
    ip -brief link show
    exit 1
  fi
  echo "[*] Modo CLASE: habilitando puente público sobre '$IFACE' en el Vagrantfile..."
  sed -i -E "s#^(\s*)# *(linux|win)\.vm\.network \"public_network\".*#\1\2.vm.network \"public_network\", bridge: \"$IFACE\"#" Vagrantfile 2>/dev/null || true
  # Sustitución más robusta línea por línea (evita depender de un solo sed complejo):
  python3 - "$IFACE" <<'PYEOF'
import re, sys
iface = sys.argv[1]
with open("Vagrantfile") as f:
    content = f.read()
content = re.sub(
    r'#\s*(linux|win)\.vm\.network "public_network".*',
    lambda m: f'{m.group(1)}.vm.network "public_network", bridge: "{iface}"',
    content
)
with open("Vagrantfile", "w") as f:
    f.write(content)
PYEOF
  echo "    Líneas public_network activas ahora:"
  grep -n "public_network" Vagrantfile
else
  echo "[*] Modo LOCAL (host-only). Las líneas public_network quedan comentadas."
fi

echo "[*] Validando Vagrantfile..."
vagrant validate

if [ -n "$ONLY_NODE" ]; then
  NODES="$ONLY_NODE"
else
  NODES="linux windows"
fi

for NODE in $NODES; do
  echo
  echo "=================================================================="
  echo "[*] Levantando nodo: $NODE"
  echo "=================================================================="
  vagrant up "$NODE" --provision
done

echo
echo "[OK] Range desplegado. Próximo paso recomendado:"
echo "     vagrant snapshot save linux limpio   # una vez, con el range limpio"
echo "     vagrant snapshot save windows limpio"
echo "     ./03_verify_range.sh                 # smoke test de los 16 elementos"
