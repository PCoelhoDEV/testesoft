<?php
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_FILES['testimonial_img'])) {
    $name = basename($_FILES['testimonial_img']['name']);
    move_uploaded_file($_FILES['testimonial_img']['tmp_name'], __DIR__ . '/uploads/' . $name);
    header('Location: /depoimentos/');
    exit;
}
?>
<form method="post" enctype="multipart/form-data">
  <input type="file" name="testimonial_img">
  <button>Enviar depoimento</button>
</form>
