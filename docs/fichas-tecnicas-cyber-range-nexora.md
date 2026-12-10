# Fichas técnicas — Cyber Range Nexora S.A.

Proyecto Integrador de Pentesting — Universidad Veracruzana, Facultad de Estadística e Informática.

Laboratorio reproducible de dos nodos deliberadamente vulnerables para ejercicios de pentesting entre equipos, en un entorno controlado y aislado. Todos los datos, usuarios y correos del range son ficticios.

| Campo | Dato |
| --- | --- |
| Repositorio | https://github.com/kikipommi/cyber-range |
| Dominio simulado | `nexora.intra` |
| Red interna | `10.10.10.0/24` (host-only) |
| Nodos | `srv-nexora` — 10.10.10.10 · `win-nexora` — 10.10.10.20 |
| Tipo de range | Híbrido |
| Despliegue | Vagrant + Ansible + VirtualBox |
| Nombre / matrícula / fecha | [Completar por el equipo antes de entregar] |

## Diagrama de red

```mermaid
flowchart TB
    ATAC["Equipo atacante / docente<br/>solo en sesión autorizada"]
    AP["Interfaz puente (public_network)<br/>DHCP del AP del laboratorio"]
    HOST["Host anfitrión<br/>VirtualBox + Vagrant + Ansible"]
    subgraph RED["Red host-only 10.10.10.0/24 — sin salida directa a Internet"]
        SRV["srv-nexora<br/>10.10.10.10<br/>Ubuntu 20.04"]
        WIN["win-nexora<br/>10.10.10.20<br/>Windows Server 2008 R2"]
    end
    USB["Puerto USB del host<br/>sin control de dispositivos<br/>pasa a win-nexora"]
    ATAC --> AP --> HOST
    HOST --> SRV
    HOST --> WIN
    SRV <-->|"SMB / NFS — movimiento lateral"| WIN
    USB --> WIN
```

La red host-only es la red del ejercicio: por ella se comunican los nodos entre sí. La interfaz puente no es la red interna del range; es el acceso temporal para que el equipo atacante y el docente lleguen a los objetivos durante la sesión autorizada, y debe desactivarse fuera de esa sesión.

### Direccionamiento IP

| Elemento | Dirección / red | Modo | Función |
| --- | --- | --- | --- |
| srv-nexora | 10.10.10.10/24 | Host-only | Objetivo Linux |
| win-nexora | 10.10.10.20/24 | Host-only | Objetivo Windows |
| Red interna | 10.10.10.0/24 | Host-only | Tráfico entre nodos |
| Interfaz puente | DHCP del AP | Puente | Acceso solo en sesión autorizada |
| Host anfitrión | Según red local | — | Orquestación; no es objetivo |

## Tipo de range y componentes NICE

Tipo declarado: **Híbrido**. El range combina simulación —dos máquinas virtuales que replican una red corporativa pequeña— con un elemento físico real conectado al entorno: el puerto USB del host que VirtualBox pasa a `win-nexora` (ver ficha 11.2).

| Componente NICE | Qué lo cumple en Nexora |
| --- | --- |
| Infraestructura subyacente | Host del equipo con VirtualBox; red host-only 10.10.10.0/24 y, solo en sesión, AP del laboratorio |
| Capa de virtualización | Oracle VirtualBox |
| Capa de orquestación | Vagrant (ciclo de vida de las VM) + Ansible (provisionamiento) |
| Infraestructura objetivo | `srv-nexora` y `win-nexora` con los servicios de esta ficha |
| RLMS | Repositorio del proyecto con el código, esta documentación, las fichas técnicas y el procedimiento de reseteo; calificación por la rúbrica del Proyecto Integrador |
| Registro y repetición | Logs por nodo, snapshots antes/después de cada sesión y restauración del snapshot limpio |

## Ficha técnica 11.1 — srv-nexora (Linux)

| Campo (11.1) | srv-nexora |
| --- | --- |
| Nombre / hostname | `srv-nexora` |
| SO y versión | Ubuntu 20.04 (box `bento/ubuntu-20.04`) |
| IP | 10.10.10.10 — red host-only 10.10.10.0/24 |
| Servicios y puertos | 21 FTP, 23 Telnet, 80 HTTP (Apache/PHP), 139/445 Samba, 2049 NFS, 6200 backdoor emulado, 7000 servicio DoS de laboratorio |
| Usuarios señuelo | `admin`, `recepcion`, `backup`, `j.ramirez` y la cuenta oculta `svc-maint` |
| Vulnerabilidades | SQLi en `login.php`, subida sin validar, inyección de comandos en `tracertool.cgi`, SUID con buffer overflow, sudo NOPASSWD, cron inseguro, SMB/NFS sin control, credenciales débiles, backdoor en 6200 |
| Logs | [Confirmar rutas en vivo] Apache, autenticación del sistema y servicios de red del nodo |
| Reseteo | `vagrant snapshot restore limpio`, o `vagrant destroy` + `vagrant up linux` |

## Ficha técnica 11.1 — win-nexora (Windows)

| Campo (11.1) | win-nexora |
| --- | --- |
| Nombre / hostname | `win-nexora` |
| SO y versión | Windows Server 2008 R2 — Metasploitable3, variante reducida |
| IP | 10.10.10.20 — red host-only 10.10.10.0/24 |
| Servicios y puertos | 21 FTP (IIS), 80 HTTP (IIS), 161/UDP SNMP, 445 SMBv1, 3389 RDP, 5985 WinRM |
| Usuarios señuelo | `vagrant`, `administrator`, `a.rivera`, `svc_backup` y cuentas base de Metasploitable3 |
| Vulnerabilidades | SMBv1 / MS17-010, unquoted service path (`NexoraAgent`), AlwaysInstallElevated, script con credencial embebida, webshell de laboratorio en IIS, credenciales débiles, puerto USB sin control |
| Logs | [Confirmar en vivo] Visor de eventos de Windows (Sistema, Seguridad y Aplicación) y logs de IIS |
| Reseteo | `vagrant snapshot restore limpio`, o `vagrant destroy` + `vagrant up windows` |

> **Variante reducida de Windows:** aunque el firewall conserve reglas, no están presentes Tomcat, Struts, Jenkins, GlassFish, Rails, ElasticSearch, ManageEngine, WordPress/phpMyAdmin ni MySQL/WAMP, porque sus descargas originales están fuera de servicio. La contraparte no debe perseguir esos puertos.

## Ficha de servicios y puertos — srv-nexora (10.10.10.10)

| Puerto | Servicio | Condición intencional | Objetivo didáctico |
| --- | --- | --- | --- |
| 21/TCP | FTP (vsftpd) | Acceso anónimo | Detectar servicios heredados |
| 23/TCP | Telnet | Texto plano sin cifrado | Observar credenciales en tránsito |
| 80/TCP | Apache + PHP | SQLi, subida sin validar, inyección CGI | Práctica web completa |
| 139, 445/TCP | Samba | Compartido sin autenticación (guest) | Enumeración y movimiento lateral |
| 2049/TCP/UDP | NFS | Exportación rw con `no_root_squash` | Riesgo de exportaciones permisivas |
| 6200/TCP | Backdoor emulado | Emula el comportamiento de CVE-2011-2523 | Reconocer un backdoor; no es el vsftpd original |
| 7000/TCP | Servicio de laboratorio | Aplicación sensible a alta carga | DoS controlado y recuperación |

## Ficha de servicios y puertos — win-nexora (10.10.10.20)

| Puerto | Servicio | Condición intencional | Objetivo didáctico |
| --- | --- | --- | --- |
| 21/TCP | FTP (IIS) | Servicio FTP habilitado | Enumeración de servicios heredados |
| 80/TCP | IIS | Webshell de laboratorio y banderas CTF | Impacto de una webshell |
| 161/UDP | SNMP | Comunidad por defecto | Enumeración por SNMP mal configurado |
| 445/TCP | SMBv1 | SMBv1 habilitado; MS17-010 | CVE conocido sin parchear |
| 3389/TCP | RDP | Acceso remoto habilitado | Superficie de acceso remoto |
| 5985/TCP | WinRM | Administración remota habilitada | Administración remota en Windows |

## Usuarios y credenciales señuelo

Todas las credenciales de esta sección son ficticias, existen solo dentro del range y forman parte de la superficie intencional de autenticación débil. No corresponden a cuentas reales y no deben reutilizarse fuera del laboratorio.

### Linux — srv-nexora

| Usuario | Contraseña señuelo | Rol en el ejercicio |
| --- | --- | --- |
| admin | admin123 | Cuenta señuelo, contraseña débil |
| recepcion | recepcion | Señuelo; ruta de escalamiento por sudo |
| backup | backup123 | Cuenta señuelo |
| j.ramirez | oficina123 | Usuario ficticio para OSINT interno |
| svc-maint | maint! | Cuenta oculta con UID 0 — backdoor (elemento 8) |

### Windows — win-nexora

| Usuario | Contraseña señuelo | Rol en el ejercicio |
| --- | --- | --- |
| vagrant | vagrant | Administrador local de la box |
| administrator | vagrant | Administrador integrado, contraseña débil |
| a.rivera | Nexora2024 | Cuenta diseñada en Administrators |
| svc_backup | Backup#2024 | Cuenta de servicio diseñada |

Cuentas base de Metasploitable3 que conserva la box: `leia_organa`, `luke_skywalker`, `han_solo`, `artoo_detoo`, `c_three_pio`, `ben_kenobi`, `darth_vader`, `anakin_skywalker`, `jarjar_binks`, `lando_calrissian`, `boba_fett`, `jabba_hutt`, `greedo`, `chewbacca` y `kylo_ren`, cada una con la contraseña ficticia propia de esa distribución de laboratorio, documentada en la documentación base del equipo.

## Matriz de los 16 elementos mínimos

El estado distingue lo funcional de lo parcial y de lo solo documentado, para que la defensa no afirme más de lo que el range puede demostrar en vivo.

| # / Categoría | Dónde está | Estado según la base |
| --- | --- | --- |
| 1. OSINT interno | Linux: `employees.csv`, `leaked_note.txt` | Funcional — verificar en la VM |
| 2. Web (2) | `login.php` (SQLi), `upload.php` sin validar | Funcional |
| 3. Inyección de comandos (2) | `/cgi-bin/tracertool.cgi` | Parcial: consta 1 vector |
| 4. CVE (2) | MS17-010 en Windows; emulación CVE-2011-2523 en 6200 | Parcial: 1 real + 1 emulado |
| 5. Escalamiento (2) | Linux: SUID/sudo/cron — Windows: unquoted path / AlwaysInstallElevated | Funcional |
| 6. Movimiento lateral (2) | SMB guest y NFS en Linux; SMB en Windows | Funcional |
| 7. Autenticación (2) | Credenciales débiles en ambos nodos | Funcional |
| 8. Backdoor (1) | `svc-maint` UID 0 y servicio en 6200 | Funcional y documentado |
| 9. Rootkit (1) | Documentado en la base | No activado: requiere autorización del docente |
| 10. Buffer overflow (1) | Binario SUID `/opt/mnt/vuln` | Funcional — confirmar en vivo |
| 11. Bash / PowerShell (2) | Script de respaldo en Linux y script en Windows (`C:\scripts\`) | Funcional — confirmar rutas |
| 12. DoS (1) | Servicio en puerto 7000 | Funcional controlado |
| 13. Malware simulado (1) | Archivo de prueba EICAR y beacon simulado | Funcional simulado, sin propagación |
| 14. Ingeniería social | Material de phishing y notas en el repo/portal | Parcial: confirmar despliegue dentro de la VM |
| 15. Red (1) | Telnet y FTP en texto plano | Funcional |
| 16. Física / hardware (1) | USB sin control en win-nexora | Funcional como superficie; ver ficha 11.2 |

## Curaduría CVE/CWE

Dificultad progresiva: reconocimiento y credenciales débiles abren el ejercicio, las vulnerabilidades web y de red lo desarrollan, y el escalamiento con el movimiento lateral lo cierran.

| Vulnerabilidad | Referencia | Dificultad |
| --- | --- | --- |
| Inyección SQL en `login.php` | CWE-89 | Baja |
| Subida de archivos sin validar | CWE-434 | Baja–media |
| Inyección de comandos en CGI | CWE-78 | Baja |
| Backdoor emulado vsftpd | CVE-2011-2523 / CWE-506 | Media — declarar siempre que es emulación |
| EternalBlue / SMBv1 | CVE-2017-0144 (MS17-010) | Media |
| Buffer overflow en binario SUID | CWE-120 / CWE-121 | Alta |
| Unquoted service path | CWE-428 | Media |
| AlwaysInstallElevated | Configuración insegura de Installer | Media |
| Credenciales débiles / en texto plano | CWE-798 / CWE-521 | Baja |
| Recursos SMB/NFS sin control | CWE-862 / CWE-200 | Baja–media |
| Servicios en texto plano (Telnet/FTP) | CWE-319 | Baja |

## Ficha 11.2 — Punto de integración física

Esta ficha documenta la vulnerabilidad física que el propio range ofrece, tal como consta en la documentación base del equipo. Describe la superficie del range, no un dispositivo nuevo.

| Campo (11.2) | Punto de integración Nexora |
| --- | --- |
| Vulnerabilidad del range | Puerto USB de win-nexora sin bloqueo ni control de dispositivos |
| Cómo está configurada | La VM Windows define un filtro USB sin vendor ID ni product ID, de modo que VirtualBox pasa a la VM el dispositivo que se conecte al host mientras la VM está encendida |
| Categoría que audita | HID / USB — periféricos que se presentan como teclado u otro dispositivo USB |
| Principio que se estudia | Un sistema que confía por defecto en cualquier periférico USB nuevo permite que un dispositivo no autorizado interactúe con la sesión; la defensa es una política de control de dispositivos |
| Fase del pentest | Acceso inicial / ejecución, en la fase acordada en las reglas de compromiso |
| Evidencia esperada | Registro de conexión, hora, sesión afectada y resultado observado, más captura o log del nodo |
| Plataforma y BOM del prototipo | [Completar con el prototipo real: plataforma, componentes y costo. No consta en la documentación base] |
| Manual de uso del prototipo | [Adjuntar el manual propio del equipo] |
| Consideraciones de seguridad | Uso solo en el laboratorio y contra win-nexora, con autorización del docente y de la contraparte; retirar el dispositivo y restaurar el snapshot al terminar |
| Mitigación recomendada | Política de control de dispositivos USB, bloqueo de puertos no necesarios, lista de dispositivos permitidos y registro de conexiones |

## Logs, sensores y reseteo

| Aspecto | srv-nexora (Linux) | win-nexora (Windows) |
| --- | --- | --- |
| Logs | [Confirmar rutas en vivo] Apache, autenticación y servicios de red | Visor de eventos (Sistema, Seguridad, Aplicación) y logs de IIS |
| Sensores / evidencia | Accesos web, conexiones a compartidos, capturas de red | Inicios de sesión, conexiones USB, actividad de servicios |
| Snapshot limpio | Tras provisionar y verificar puertos | Tras provisionar y verificar puertos |
| Reseteo | Restaurar snapshot limpio; si falla, destruir y levantar solo Linux | Restaurar snapshot limpio; si falla, destruir y levantar solo Windows |
| Apagado | `vagrant halt` desde el host | `vagrant halt` desde el host |

## Checklist de autoevaluación 11.6 (Apéndice A)

| Punto del checklist | Respuesta de Nexora |
| --- | --- |
| Caso(s) de uso | Educativo: práctica de pentest por fases entre equipos y defensa del diseño |
| Ubicación | Laboratorio on-premises, en el host del equipo; sin exposición a Internet |
| Nivel de sofisticación | Intermedio: VirtualBox, Vagrant y Ansible básicos; levantamiento automatizado |
| Tipo de currículo | Ad-hoc, diseño propio del equipo |
| Alineación a estándares | NICE Workforce Framework, PTES y OWASP; referencias CVE/CWE en esta ficha |
| Herramientas de evaluación | Logs y snapshots, calificación por rúbrica, evaluación individual y de equipo |
| Escalabilidad | 2 nodos para 1 equipo atacante por sesión; cuello de botella: RAM del host (alrededor de 6 GB libres) |
| Evidencia que acompaña | Esta ficha, diagrama de red, ficha 11.2, matriz de 16 elementos y repositorio |

## Vinculación NICE Workforce Framework

| Rol | Categorías NICE | Cómo se refleja |
| --- | --- | --- |
| Constructor | Securely Provision; Operate and Maintain | Diseño de red, IaC, fichas, logs y reseteo |
| Pentester (contraparte) | Protect and Defend; Analyze | Ejecución por fases, análisis de evidencia y matriz hallazgo-riesgo-mitigación |
| Ambos | Collect and Operate (solo OSINT interno) | Recolección de información ficticia interna del propio range |

## Brechas conocidas antes de la entrega

- **Segunda inyección de comandos:** consta un solo vector (`tracertool.cgi`). Cerrar exige un segundo vector distinto y documentado, o declarar el elemento como parcial.
- **Rootkit (elemento 9):** documentado pero no activado; requiere autorización expresa del docente.
- **CVE-2011-2523:** el servicio del puerto 6200 emula el comportamiento; no es el software vulnerable original.
- **Red puente frente a aislamiento:** confirmar la configuración final y hacer que `Vagrantfile`, diagrama y esta ficha digan lo mismo.
- **Ingeniería social dentro de la VM:** confirmar que el material de phishing y el sitio interno asociado estén desplegados dentro de `srv-nexora`, no solo en el repositorio.
- **Ficha del prototipo:** completar plataforma, BOM y costo con el prototipo real del equipo.
- **Datos de portada:** completar nombres, matrículas y fecha, y confirmar en vivo rutas de logs y recursos de cada box.

## Referencias

- Proyecto Integrador de Pentesting 2026-1 — Diseño de un Cyber Range, un Prototipo de Hardware y Ejecución de un Pentest Integrado. Universidad Veracruzana, Facultad de Estadística e Informática.
- Repositorio del proyecto: https://github.com/kikipommi/cyber-range
- Documentación base del equipo: Documentación técnica del Cyber Range Nexora S.A.
- Guía NICE de cyber ranges y NICE Workforce Framework, en la taxonomía y categorías citadas por la asignación.
