<?php
require_once __DIR__.'/../helpers/bootstrap.php';
method('GET'); respond(true,'Session valid',public_user(user()));
