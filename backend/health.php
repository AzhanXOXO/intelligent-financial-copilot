<?php
require_once __DIR__.'/helpers/bootstrap.php'; method('GET');
query('SELECT 1'); respond(true,'API is healthy',['php'=>'running','database'=>'connected','api'=>'online']);
