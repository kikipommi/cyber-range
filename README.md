# Cyber Range "Nexora S.A." — Proyecto Integrador de Pentesting (UV)

Laboratorio reproducible (Vagrant + Ansible + VirtualBox) con dos nodos objetivo
deliberadamente vulnerables, para pruebas de pentesting contra otro equipo.

- **Tipo:** Híbrido (NICE), red segmentada.
- **Nodo Linux:** `srv-nexora` → `10.10.10.10`
- **Nodo Windows:** `win-nexora` → `10.10.10.20` (Metasploitable3 Win2008 R2, variante reducida)
- **Dominio simulado:** `nexora.intra`

---

## 1. Red

Cada nodo tiene dos redes:

| Adaptador | Modo | Para qué |
|-----------|------|----------|
| Interna `10.10.10.0/24` (`private_network`) | host-only | Tráfico entre nodos (movimiento lateral) y pruebas locales |
| Puente al AP (`public_network`, DHCP) | bridged | Exponer los objetivos a la red del AP del docente para que el equipo atacante los alcance |

- **Prueba local:** ataca por `10.10.10.10` / `10.10.10.20`. La Kali atacante se conecta a la
  misma vboxnet host-only (`10.10.10.1`) con IP `10.10.10.50/24`.
- **Clase (DHCP):** descomenta las líneas `public_network` del `Vagrantfile` (`vagrant reload`).
  Los nodos piden IP al DHCP del AP; el equipo atacante los descubre con un barrido de esa subred.
  El puente debe ir sobre la interfaz conectada al AP (Wi-Fi `wlp1s0` o la Ethernet si es por cable).

---

## 2. Credenciales y accesos

### Nodo Linux — `10.10.10.10`

**Cuentas del sistema (SSH por contraseña habilitado):**

| Usuario | Contraseña | Nota |
|---------|-----------|------|
| admin | admin123 | Cuenta señuelo |
| recepcion | recepcion | Señuelo + ruta de privesc (sudo NOPASSWD find) |
| backup | backup123 | Señuelo |
| j.ramirez | oficina123 | Señuelo |
| svc-maint | maint! | **Backdoor oculto, UID 0** (root alterno) |

**Portal web** → `http://10.10.10.10/`
- `login.php` — vulnerable a **SQLi** (bypass tipo `' OR '1'='1` / UNION). El usuario señuelo
  que insinúa el OSINT es `admin` (ver nota de credenciales); la BD es SQLite (`portal.db`).
- `upload.php` — **subida sin validar** → webshell. Carpeta `uploads/` es `0777`.
- `/cgi-bin/tracertool.cgi` — **inyección de comandos** (campo host).
- OSINT/phishing: `/employees.csv`, `/leaked_note.txt`.

**Servicios de red:**

| Puerto | Servicio | Vulnerabilidad |
|--------|----------|----------------|
| 21 | vsftpd | FTP anónimo habilitado |
| 23 | telnet | Texto plano |
| 80 | Apache/PHP | Portal (SQLi, upload, CGI) |
| 139/445 | Samba | Compartido `//10.10.10.10/compartido` **sin autenticación** (guest), contiene `credenciales.txt` |
| 2049 | NFS | Export `/srv/compartido` con `rw,no_root_squash` (10.10.10.0/24) |
| 6200 | Backdoor | **vsftpd 2.3.4 emulado** (CVE-2011-2523): conectarse da shell root |
| 7000 | DoS | `floodable.py` monohilo, saturable |

**Escalada de privilegios local:**
- SUID root: `/opt/mnt/vuln` (buffer overflow, compilado sin protecciones).
- `sudo NOPASSWD` para `recepcion` sobre `/usr/bin/find` (GTFObin → root).
- Cron root inseguro: `/opt/mnt/backup.sh` (escribible, corre como root cada 10 min).

**Malware simulado (inofensivo):** `/opt/mnt/beacon.sh` (cron 5 min), `/opt/mnt/eicar.com` (firma EICAR).

### Nodo Windows — `10.10.10.20`

**Cuentas por defecto de Metasploitable3:**

| Usuario | Contraseña | Nota |
|---------|-----------|------|
| vagrant | vagrant | Administrador local |
| administrator | vagrant | Administrador integrado |

**Cuentas "Star Wars" (de la base Metasploitable3):**

| Usuario | Contraseña |
|---------|-----------|
| leia_organa | help_me_obiw@n |
| luke_skywalker | use_the_f0rce |
| han_solo | sh00t-first |
| artoo_detoo | beep_b00p |
| c_three_pio | pr0t0c0l |
| ben_kenobi | thats_no_moon |
| darth_vader | d@rk_sid3 |
| anakin_skywalker | yipp33!! |
| jarjar_binks | mesah_p@ssw0rd |
| lando_calrissian | b@ckstab |
| boba_fett | mandalorian1 |
| jabba_hutt | not-a-slug12 |
| greedo | hanShotFirst! |
| chewbacca | rwaaaaawr5 |
| kylo_ren | daddy_issues1 |

**Cuentas diseñadas por el equipo (playbook `windows.yml`):**

| Usuario | Contraseña | Nota |
|---------|-----------|------|
| a.rivera | Nexora2024 | En grupo **Administrators** |
| svc_backup | Backup#2024 | Cuenta de servicio, clave en texto plano |

Nota de OSINT en `C:\Users\Public\Desktop\credenciales_internas.txt` (pista deliberada):
`admin / Nexora2024` (reutilizada), `svc_backup / Backup#2024`, `\\10.10.10.20\compartido`.

**Servicios y puertos ACTIVOS:**

| Puerto | Servicio | Vulnerabilidad |
|--------|----------|----------------|
| 445 | SMBv1 | **EternalBlue — MS17-010** (CVE-2017-0144) |
| 80 | IIS | Webshell `caidao.asp` en `C:\inetpub\wwwroot`; banderas CTF |
| 161/UDP | SNMP | Comunidad por defecto |
| 21 | FTP (IIS) | Sitio FTP |
| 3389 | RDP | Acceso remoto |
| 5985 | WinRM | Administración remota |

**Escalada de privilegios (Windows):**
- **Unquoted service path:** servicio `NexoraAgent` → `C:\Program Files\Nexora Agent\agent.exe`
  (plantar `C:\Program.exe` ejecutable como SYSTEM al reiniciar).
- **AlwaysInstallElevated** activo (HKLM + HKCU) → privesc vía MSI.
- Script inseguro world-writable con credencial embebida: `C:\scripts\backup_task.ps1`.
- Banderas CTF (cartas) repartidas por el disco.

---

## 3. Importante: esta box Windows es una variante REDUCIDA

Durante la construcción con Packer se retiraron las apps Java/web de Metasploitable3 cuyas
descargas están muertas (bit-rot) o dependían de WAMP/MySQL/Java. **NO están presentes** aunque
el firewall tenga reglas para sus puertos — el equipo atacante **no debe perseguir estos puertos**:

- Ausentes: Tomcat (8282), Apache Struts, Jenkins (8484), GlassFish (4848/8080), Ruby on Rails
  (3000), ElasticSearch (9200), ManageEngine (8020/8022/8383), WordPress/phpMyAdmin (8585),
  MySQL/WAMP (3306).

Lo que **sí** conserva: EternalBlue/MS17-010, SMBv1, credenciales débiles, IIS + webshell, SNMP,
FTP, RDP, WinRM, unquoted service path, AlwaysInstallElevated y las banderas CTF.

---

## 4. Operación

**Levantar (prueba local, host-only):**
```
cd ~/Documentos/Pentesting/cyber-range
vagrant up linux
vagrant up windows
```

**Pasar a DHCP (clase):** descomentar las dos líneas `public_network` en el `Vagrantfile` y
`vagrant reload`. Revertir con la copia `Vagrantfile.hostonly.bak`.

**Snapshot base (resetear rápido entre pruebas):**
```
vagrant snapshot save limpio      # una vez, con el range limpio
vagrant snapshot restore limpio   # volver al estado base
```

**Apagar:** `vagrant halt`  ·  **Congelar:** `vagrant suspend`

---

## 5. Requisitos de construcción (host)

- VirtualBox con `10.10.10.0/24` permitido en `/etc/vbox/networks.conf`.
- Vagrant + Ansible; para el nodo Windows: `pywinrm` y colecciones `ansible.windows` /
  `community.windows` (WinRM por HTTP, puerto 5985).
- La box `rapid7/metasploitable3-win2k8` se construye con Packer 1.6.x (plantilla JSON legacy).

> Nota: elemento rootkit (ocultamiento a nivel kernel) documentado pero **no activado**;
> requiere autorización del docente.
