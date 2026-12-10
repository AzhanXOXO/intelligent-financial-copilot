<?php
require_once __DIR__.'/../helpers/bootstrap.php'; require_once __DIR__.'/../helpers/analytics.php';
method('GET'); $user=user(); $period=period($_GET); [,, $start,$end]=$period;
$totals=query("SELECT COALESCE(SUM(CASE WHEN type='income' THEN amount ELSE 0 END),0) AS income,COALESCE(SUM(CASE WHEN type='expense' THEN amount ELSE 0 END),0) AS expenses,COALESCE(SUM(CASE WHEN type='income' THEN amount ELSE -amount END),0) AS balance FROM transactions WHERE user_id=?",[$user['id']])->fetch();
$monthly=query("SELECT COALESCE(SUM(CASE WHEN type='income' THEN amount ELSE 0 END),0) AS income,COALESCE(SUM(CASE WHEN type='expense' THEN amount ELSE 0 END),0) AS expenses FROM transactions WHERE user_id=? AND transaction_date>=? AND transaction_date<?",[$user['id'],$start,$end])->fetch();
$groups=query('SELECT c.id,c.name AS category,t.type,SUM(t.amount) AS amount FROM transactions t JOIN categories c ON c.id=t.category_id WHERE t.user_id=? AND t.transaction_date>=? AND t.transaction_date<? GROUP BY c.id,c.name,t.type ORDER BY SUM(t.amount) DESC',[$user['id'],$start,$end])->fetchAll();
foreach ($groups as &$group) $group['amount_cents']=cents($group['amount']); unset($group);
$budget=budget_data((int)$user['id'],$period);
$recent=query(TRANSACTION_SELECT.' WHERE t.user_id=? AND t.transaction_date>=? AND t.transaction_date<? ORDER BY t.transaction_date DESC,t.id DESC LIMIT 5',[$user['id'],$start,$end])->fetchAll();
respond(true,'Dashboard',[
 'total_income_cents'=>cents($totals['income']),'total_expenses_cents'=>cents($totals['expenses']),'balance_cents'=>cents($totals['balance']),
 'monthly_income_cents'=>cents($monthly['income']),'monthly_expenses_cents'=>cents($monthly['expenses']),
 'monthly_budget_cents'=>$budget['amount_cents'],'remaining_budget_cents'=>$budget['remaining_cents'],
 'categories'=>$groups,'recent_transactions'=>array_map('transaction_row',$recent)
]);
