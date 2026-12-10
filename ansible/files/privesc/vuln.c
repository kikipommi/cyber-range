/* VULN (Elemento 10 - Buffer Overflow): strcpy sin limite. Compilar SUID root,
   sin proteccion de pila:  gcc -fno-stack-protector -z execstack -no-pie -o vuln vuln.c */
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <stdlib.h>
void secret(){ setuid(0); setgid(0); system("/bin/bash -p"); }
void vuln(char *in){ char buf[64]; strcpy(buf, in); }
int main(int argc, char **argv){
  if (argc > 1) vuln(argv[1]);
  printf("procesado\n");
  return 0;
}
