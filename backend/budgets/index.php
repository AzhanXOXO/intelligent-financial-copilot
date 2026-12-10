<?php
require_once __DIR__.'/../helpers/bootstrap.php'; require_once __DIR__.'/../helpers/analytics.php';
$method=method('GET','PUT','POST'); $user=user();
if ($method==='GET') respond(true,'Monthly budget',budget_data((int)$user['id'],period($_GET)));
$data=body(); $period=period($data); [$month,$year]=$period;
$category=isset($data['category_id']) ? positive_id($data['category_id']) : null;
if ($category!==null) category($category,'expense');
query('INSERT INTO budgets(user_id,category_id,amount,month,year) VALUES(?,?,?,?,?) ON DUPLICATE KEY UPDATE amount=VALUES(amount)',[$user['id'],$category,amount($data),$month,$year]);
respond(true,'Budget saved',budget_data((int)$user['id'],$period));
