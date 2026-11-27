#!/bin/bash
# VULN (Elemento 3 - Inyeccion de comandos): pasa el parametro ip al shell sin sanitizar.
echo "Content-type: text/plain"
echo ""
IP=$(echo "$QUERY_STRING" | sed -n 's/^.*ip=\([^&]*\).*$/\1/p' | sed 's/%20/ /g;s/%2F/\//g')
echo "== Trazando ruta a $IP =="
eval "traceroute -m 3 $IP"   # inyectable: ip=127.0.0.1;id
