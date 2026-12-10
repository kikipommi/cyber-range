#!/bin/bash
# ======================================================================
# bootstrap_host.sh — Prepara el host (Linux) para construir el cyber range
# Nexora: VirtualBox, Vagrant, Ansible, colecciones WinRM y el permiso de
# red 10.10.10.0/24 que VirtualBox exige para redes host-only/private_network.
# Ejecutar UNA vez por máquina, antes de "vagrant up".
# ======================================================================
set -e

echo "[*] Verificando VirtualBox..."
if ! command -v VBoxManage &>/dev/null; then
  echo "    VirtualBox no está instalado."
  echo "    Instálalo con: sudo apt update && sudo apt install -y virtualbox virtualbox-ext-pack"
  exit 1
fi
VBoxManage --version

echo "[*] Verificando Vagrant..."
if ! command -v vagrant &>/dev/null; then
  echo "    Vagrant no está instalado."
  echo "    Instálalo desde https://developer.hashicorp.com/vagrant/downloads"
  echo "    o: sudo apt install -y vagrant   (puede venir desactualizado en apt)"
  exit 1
fi
vagrant --version

echo "[*] Verificando Ansible..."
if ! command -v ansible-playbook &>/dev/null; then
  echo "    Ansible no está instalado. Instalando con pip (usuario)..."
  pip3 install --user --break-system-packages ansible pywinrm || pip3 install --user ansible pywinrm
fi
ansible --version | head -1

echo "[*] Instalando colecciones de Ansible necesarias para el nodo Windows..."
ansible-galaxy collection install ansible.windows community.windows --force

echo "[*] Permitiendo el rango 10.10.10.0/24 para redes host-only de VirtualBox..."
# Sin esto, VirtualBox rechaza crear/editar el host-only adapter en 10.10.10.0/24
# con el error "IP address is not within the allowed ranges".
sudo mkdir -p /etc/vbox
VBOX_NET_CONF="/etc/vbox/networks.conf"
if [ ! -f "$VBOX_NET_CONF" ] || ! grep -q "10.10.10.0/24" "$VBOX_NET_CONF" 2>/dev/null; then
  echo "* 10.10.10.0/24" | sudo tee -a "$VBOX_NET_CONF" >/dev/null
  echo "    Agregado * 10.10.10.0/24 a $VBOX_NET_CONF"
else
  echo "    Ya estaba permitido."
fi

echo "[*] Verificando el plugin vagrant-winrm/comunicador WinRM (incluido en Vagrant moderno)..."
vagrant plugin list | grep -i winrm || echo "    (Vagrant >= 2.x trae soporte WinRM nativo, no es necesario un plugin aparte)"

echo
echo "[*] Interfaces de red disponibles en este host (útil para el bridge del día de clase):"
ip -brief link show | awk '{print "    - " $1}'

echo
echo "[OK] Host listo. Siguiente paso: ./02_deploy_range.sh"
