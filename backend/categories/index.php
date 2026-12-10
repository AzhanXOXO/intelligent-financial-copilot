<?php
require_once __DIR__.'/../helpers/bootstrap.php';
method('GET'); user(); respond(true,'Categories',query('SELECT id,name,type,icon FROM categories ORDER BY id')->fetchAll());
