<?php
// uso: php check.php <map.json> <archivo>
error_reporting(E_ALL & ~E_DEPRECATED & ~E_NOTICE & ~E_WARNING);
define('BASEPATH', '/x/'); define('APPPATH','/x/'); define('ENVIRONMENT','production'); define('FCPATH','/x/'); define('VIEWPATH','/x/');
$GLOBALS['__map'] = json_decode(file_get_contents($argv[1]), true);
spl_autoload_register(function($c){ $k=strtolower($c); if(isset($GLOBALS['__map'][$k])) require_once $GLOBALS['__map'][$k]; });
register_shutdown_function(function(){ $e=error_get_last(); if($e && in_array($e['type'],[E_ERROR,E_COMPILE_ERROR,E_CORE_ERROR,E_PARSE])) echo "FATAL|{$e['message']}|{$e['file']}:{$e['line']}\n"; });
ob_start(); require_once $argv[2]; ob_end_clean();
