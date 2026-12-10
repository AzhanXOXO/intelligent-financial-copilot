<?php
function budget_data(int $userId,array $period): array {
    [$month,$year,$start,$end]=$period;
    $rows=query("SELECT b.id,b.category_id,c.name AS category,b.amount,COALESCE((SELECT SUM(t.amount) FROM transactions t WHERE t.user_id=b.user_id AND t.type='expense' AND t.transaction_date>=? AND t.transaction_date<? AND (b.category_id IS NULL OR t.category_id=b.category_id)),0) AS spent FROM budgets b LEFT JOIN categories c ON c.id=b.category_id WHERE b.user_id=? AND b.month=? AND b.year=?",[$start,$end,$userId,$month,$year])->fetchAll();
    foreach ($rows as &$row) { $row['amount_cents']=cents($row['amount']); $row['spent_cents']=cents($row['spent']); $row['remaining_cents']=$row['amount_cents']-$row['spent_cents']; } unset($row);
    // An explicit overall limit takes precedence; otherwise category limits form the monthly plan.
    $total=query('SELECT COALESCE(MAX(CASE WHEN category_id IS NULL THEN amount END),SUM(amount),0) AS amount FROM budgets WHERE user_id=? AND month=? AND year=?',[$userId,$month,$year])->fetchColumn();
    $spent=query("SELECT COALESCE(SUM(amount),0) FROM transactions WHERE user_id=? AND type='expense' AND transaction_date>=? AND transaction_date<?",[$userId,$start,$end])->fetchColumn();
    return ['month'=>$month,'year'=>$year,'budgets'=>$rows,'amount_cents'=>cents($total),'spent_cents'=>cents($spent),'remaining_cents'=>cents($total)-cents($spent)];
}
