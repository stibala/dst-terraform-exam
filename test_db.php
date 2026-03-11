<?php
error_reporting(E_ALL);
ini_set('display_errors', 1);
$mysqli = new mysqli("wordpress-db-exam.cldawjkt00fr.eu-west-3.rds.amazonaws.com", "admin", "9C#s5'20Gp", "wordpressdb");
if ($mysqli->connect_error) {
    echo "Failure: " . $mysqli->connect_error;
} else {
    echo "Success: " . $mysqli->host_info;
}
?>
