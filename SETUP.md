# SETUP — Montar el Cyber Range "Nexora" en tu equipo

Guía para clonar el repositorio y levantar el laboratorio en tu propia máquina
(Debian/Ubuntu). El repo contiene solo el IaC (Vagrant + Ansible); la box de
Windows se comparte aparte porque pesa varios GB.

---

## 0. Qué necesitas de antemano

- Una máquina Linux (Debian/Ubuntu) con virtualización por hardware (VT-x/AMD-V) activa.
- **~6 GB de RAM libres** para correr ambos nodos (Windows pide 4 GB). Si vas justo, levanta uno a la vez.
- La **box de Windows** (`windows_2008_r2_virtualbox_0.1.0.box`) que te comparte el equipo por Drive/USB.
  No está en el repo.

---

## 1. Instalar dependencias (host)

```
sudo apt update
sudo apt install -y virtualbox vagrant git ansible
pip3 install --break-system-packages pywinrm
ansible-galaxy collection install ansible.windows community.windows
```

- `pywinrm` y las colecciones `ansible.windows` / `community.windows` son necesarias
  porque el nodo Windows se aprovisiona por **WinRM** desde el host.

## 2. Permitir la subred del range en VirtualBox

```
sudo mkdir -p /etc/vbox
printf '* 10.10.10.0/24\n* 192.168.56.0/21\n' | sudo tee /etc/vbox/networks.conf
```

- Desde VirtualBox 6.1.28 solo se permiten redes host-only en `192.168.56.0/21` por defecto.
  El range usa `10.10.10.0/24`, así que hay que autorizarla o el `vagrant up` fallará con
  "IP address ... is not within the allowed ranges".

## 3. Importar la box de Windows (nombre EXACTO)

```
vagrant box add rapid7/metasploitable3-win2k8 /ruta/a/windows_2008_r2_virtualbox_0.1.0.box
```

- El `Vagrantfile` espera ese nombre exacto. La box de Linux (`bento/ubuntu-20.04`) se
  descarga sola de Vagrant Cloud, no hay que importarla.

## 4. Clonar y levantar

```
git clone https://github.com/kikipommi/cyber-range.git
cd cyber-range
vagrant up linux
vagrant up windows
```

- El primer `up` del Windows tarda (boot + WinRM + Ansible). No apagues la VM ni cierres la terminal.
- Al levantar, Vagrant pedirá **elegir la interfaz de red para el puente** (ver sección 5).

---

## 5. Redes: local vs. clase (AP)

Cada nodo tiene dos redes:

| Red | Modo | Para qué |
|-----|------|----------|
| `10.10.10.0/24` | host-only | Tráfico interno entre nodos (movimiento lateral) y pruebas locales |
| Puente (DHCP) | bridged | Expone los objetivos a la red del AP para que el equipo atacante los alcance |

**Al hacer `vagrant up`/`reload`, Vagrant muestra una lista de interfaces para el puente.**
Elige la que esté conectada a la red del ejercicio:
- En pruebas en casa: tu Wi-Fi o Ethernet.
- El día de la clase: la interfaz conectada al **AP del docente**.

### IPs objetivo
- **Host-only (siempre fijas):** Linux `10.10.10.10`, Windows `10.10.10.20`.
- **Puente (DHCP):** las asigna el router/AP. Averígualas así:

```
vagrant ssh linux -c "ip -4 a"          # la IP de la 3a interfaz (eth2) es la del puente
```
Para Windows, míralas con un barrido desde la red:
```
nmap -sn <subred-del-AP>/24             # las MAC 08:00:27:* son las VMs (VirtualBox)
```

### Cambiar de red el día de la clase
1. Conecta tu laptop al AP del maestro **primero**.
2. `vagrant reload linux && vagrant reload windows` (reinicia → piden DHCP nuevo al AP).
3. Elige la interfaz conectada al AP cuando lo pida.
4. Verifica las IPs nuevas (comandos de arriba).

---

## 6. Máquina atacante (Kali)

Para atacar como lo hará el equipo contrario, Kali debe estar en la **misma red** que los objetivos:
- **Ataque interno:** adaptador **host-only** en la misma vboxnet que da `10.10.10.1`, IP `10.10.10.50/24`.
- **Ataque "desde el AP":** adaptador **puente** (DHCP), cae en la subred del AP junto a los objetivos.

Puedes dejarle ambos adaptadores a Kali y tener los dos caminos.

---

## 7. Credenciales, puertos y vectores

Todo el detalle (usuarios, contraseñas, servicios, CVEs y PoC por elemento) está en el
**`README.md`** del repositorio.

---

## 8. Resetear entre pruebas

```
vagrant snapshot save limpio      # una vez, con el range recién levantado
vagrant snapshot restore limpio   # volver al estado base tras romper algo
```

Apagar ordenado: `vagrant halt`  ·  Congelar en RAM: `vagrant suspend`

---

## 9. Problemas frecuentes

| Síntoma | Causa / solución |
|---------|------------------|
| `IP ... not within the allowed ranges` | Falta el paso 2 (`/etc/vbox/networks.conf`). |
| `vagrant up` pide interfaz y no sé cuál | La conectada a la red del ejercicio (AP en clase). |
| El nodo no toma IP del AP por Wi-Fi | Algunos APs descartan la MAC de la VM. Usa **cable Ethernet** al AP. |
| Las VMs tienen IP pero nadie las ve desde otra máquina | El AP puede tener **aislamiento de clientes (AP isolation)**. Lo configura el docente. |
| Falla el `provision` del Windows (WinRM/SSL) | Revisa que instalaste `pywinrm` y las colecciones (paso 1). |
| Antivirus pone en cuarentena archivos al clonar | Normal: el repo incluye `eicar.com` y webshells de laboratorio. |
