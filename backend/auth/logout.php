<?php
require_once __DIR__.'/../helpers/bootstrap.php';
method('POST'); $user=user(); query('DELETE FROM user_sessions WHERE id=?',[$user['session_id']]); respond(true,'Logged out');
