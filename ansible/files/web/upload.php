<?php
// VULN (Elemento 2 - Web): subida de archivos sin validar tipo/extension -> webshell.
if (!empty($_FILES['f'])) {
  $dest = '/var/www/nexora/uploads/'.basename($_FILES['f']['name']);
  move_uploaded_file($_FILES['f']['tmp_name'], $dest);
  echo "Archivo subido: <a href='/uploads/".basename($_FILES['f']['name'])."'>ver</a>";
}
?>
<form method="POST" enctype="multipart/form-data">
  <input type="file" name="f"><button>Subir</button>
</form>
