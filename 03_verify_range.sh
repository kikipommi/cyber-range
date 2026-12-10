#!/bin/bash
# ======================================================================
# verify_range.sh — Smoke test de los elementos del cyber range Nexora.
# Ejecutar desde la máquina atacante (Kali) con acceso a 10.10.10.0/24,
# o desde el propio host en prueba local. No explota nada, solo confirma
# que cada servicio/vulnerabilidad está arriba y responde.
# Requiere: nc, curl; opcionales: smbclient, showmount (nfs-common), nmap.
# ======================================================================

LINUX_IP="${1:-10.10.10.10}"
WIN_IP="${2:-10.10.10.20}"

PASS=0
FAIL=0

check() {
  local desc="$1"; shift
  if "$@" &>/dev/null; then
    echo "  [OK]   $desc"
    PASS=$((PASS+1))
  else
    echo "  [FAIL] $desc"
    FAIL=$((FAIL+1))
  fi
}

port_open() { timeout 3 bash -c "cat < /dev/null > /dev/tcp/$1/$2" ; }

echo "== Nodo Linux ($LINUX_IP) =="
check "21/tcp FTP (vsftpd)"            port_open "$LINUX_IP" 21
check "22/tcp SSH"                     port_open "$LINUX_IP" 22
check "23/tcp telnet"                  port_open "$LINUX_IP" 23
check "80/tcp HTTP (portal)"           port_open "$LINUX_IP" 80
check "139/tcp SMB (NetBIOS)"          port_open "$LINUX_IP" 139
check "445/tcp SMB"                    port_open "$LINUX_IP" 445
check "2049/tcp NFS"                   port_open "$LINUX_IP" 2049
check "6200/tcp backdoor vsftpd 2.3.4" port_open "$LINUX_IP" 6200
check "7000/tcp servicio DoS"          port_open "$LINUX_IP" 7000

echo
echo "-- Portal web --"
check "index.html accesible"      bash -c "curl -sf http://$LINUX_IP/index.html"
check "login.php responde"        bash -c "curl -sf -X POST -d 'username=x&password=x' http://$LINUX_IP/login.php"
check "upload.php responde"       bash -c "curl -sf http://$LINUX_IP/upload.php"
check "employees.csv (OSINT)"     bash -c "curl -sf http://$LINUX_IP/employees.csv"
check "leaked_note.txt (OSINT)"   bash -c "curl -sf http://$LINUX_IP/leaked_note.txt"
check "CGI inyectable responde"   bash -c "curl -sf 'http://$LINUX_IP/cgi-bin/tracertool.cgi?ip=127.0.0.1'"

if command -v smbclient &>/dev/null; then
  echo
  echo "-- SMB (guest) --"
  check "listar \\\\$LINUX_IP\\compartido (guest)" \
    bash -c "smbclient -N -L //$LINUX_IP/ | grep -qi compartido"
else
  echo "  (smbclient no instalado: omito prueba de listado SMB)"
fi

if command -v showmount &>/dev/null; then
  echo
  echo "-- NFS --"
  check "export /srv/compartido visible" bash -c "showmount -e $LINUX_IP | grep -q compartido"
fi

echo
echo "== Nodo Windows ($WIN_IP) =="
check "21/tcp FTP (IIS)"       port_open "$WIN_IP" 21
check "80/tcp IIS"             port_open "$WIN_IP" 80
check "445/tcp SMBv1 (MS17-010)" port_open "$WIN_IP" 445
check "3389/tcp RDP"           port_open "$WIN_IP" 3389
check "5985/tcp WinRM"         port_open "$WIN_IP" 5985

check "webshell caidao.asp responde" bash -c "curl -sf http://$WIN_IP/caidao.asp"

if command -v smbclient &>/dev/null; then
  echo
  echo "-- SMB con credenciales reutilizadas (a.rivera / Nexora2024) --"
  check "listar \\\\$WIN_IP\\compartido con a.rivera" \
    bash -c "smbclient -U 'a.rivera%Nexora2024' -L //$WIN_IP/ | grep -qi compartido"
fi

if command -v nmap &>/dev/null; then
  echo
  echo "-- MS17-010 / EternalBlue (requiere nmap con vulners/smb-vuln-ms17-010) --"
  nmap -p445 --script smb-vuln-ms17-010 "$WIN_IP" 2>/dev/null | sed 's/^/  /'
fi

echo
echo "=================================================================="
echo "Resumen: $PASS OK, $FAIL con fallas."
echo "Un FAIL en 23/tcp telnet, SMB guest o el share compartido de Windows"
echo "suele indicar que faltan las correcciones de ansible/linux.yml y"
echo "ansible/windows.yml incluidas en fixes.patch — vuelve a provisionar"
echo "con 'vagrant provision <nodo>' tras aplicar el parche."
echo "=================================================================="
[ "$FAIL" -eq 0 ]
