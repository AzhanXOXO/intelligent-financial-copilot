<?php
require_once __DIR__.'/../helpers/bootstrap.php';
$method=method('GET','POST','PUT','DELETE'); $user=user();
if ($method==='GET') {
    $where=['t.user_id=?']; $args=[$user['id']];
    if (isset($_GET['month']) || isset($_GET['year'])) { [,, $start,$end]=period($_GET); $where[]='t.transaction_date>=? AND t.transaction_date<?'; array_push($args,$start,$end); }
    if (isset($_GET['type'])) { if (!in_array($_GET['type'],['income','expense'],true)) respond(false,'Invalid type',null,400); $where[]='t.type=?'; $args[]=$_GET['type']; }
    if (isset($_GET['category_id'])) { $where[]='t.category_id=?'; $args[]=positive_id($_GET['category_id']); }
    if (isset($_GET['search'])) { $search=text_field($_GET,'search',0,100); $where[]='(t.description LIKE ? OR c.name LIKE ?)'; array_push($args,'%'.$search.'%','%'.$search.'%'); }
    $rows=query(TRANSACTION_SELECT.' WHERE '.implode(' AND ',$where).' ORDER BY t.transaction_date DESC,t.id DESC',$args)->fetchAll();
    respond(true,'Transactions',array_map('transaction_row',$rows));
}
$data=body();
if ($method==='POST') {
    $fields=transaction_fields($data);
    query('INSERT INTO transactions(user_id,category_id,type,amount,description,transaction_date) VALUES(?,?,?,?,?,?)',[$user['id'],...$fields]);
    $id=db()->lastInsertId();
} else {
    $id=positive_id($data['id'] ?? null);
    if (!query('SELECT id FROM transactions WHERE id=? AND user_id=?',[$id,$user['id']])->fetch()) respond(false,'Transaction not found',null,404);
    if ($method==='DELETE') { query('DELETE FROM transactions WHERE id=? AND user_id=?',[$id,$user['id']]); respond(true,'Transaction deleted'); }
    $fields=transaction_fields($data);
    query('UPDATE transactions SET category_id=?,type=?,amount=?,description=?,transaction_date=? WHERE id=? AND user_id=?',[...$fields,$id,$user['id']]);
}
respond(true,$method==='POST'?'Transaction created':'Transaction updated',transaction_row(query(TRANSACTION_SELECT.' WHERE t.id=? AND t.user_id=?',[$id,$user['id']])->fetch()),$method==='POST'?201:200);
