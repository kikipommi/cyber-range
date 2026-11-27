<?php
// VULN (Elemento 2 - Web): SQL Injection. Entrada concatenada sin preparar.
$db = new SQLite3('/var/www/nexora/portal.db');
$u = $_POST['username'] ?? '';
$p = $_POST['password'] ?? '';
if ($u !== '') {
  $q = "SELECT * FROM usuarios WHERE usuario='$u' AND clave='$p'"; // inyectable
  $r = $db->query($q);
  $row = $r->fetchArray();
  if ($row) { echo "<h2>Bienvenido ".htmlspecialchars($row['usuario'])." (rol: ".$row['rol'].")</h2>";
              echo "<p>Panel del portal corporativo Nexora.</p>"; }
  else { echo "<p>Credenciales incorrectas.</p>"; }
}
?>
<form method="POST">
  Usuario: <input name="username"><br>
  Clave: <input name="password" type="password"><br>
  <button>Entrar</button>
</form>
<!-- TODO: migrar a consultas preparadas antes de produccion -->
