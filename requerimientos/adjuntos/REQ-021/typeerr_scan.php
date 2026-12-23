<?php
// Uso: php typeerr_scan.php <repo> > salida.tsv
// Inventaria llamadas a funciones internas que en PHP 8 tiran TypeError si reciben null/escalar/objeto
// (en 5.6 eran warning + return null). Clasifica el riesgo por la forma del argumento.
$fns = [
    // nombre => índice del argumento que tiene que ser array
    'count' => 0, 'sizeof' => 0, 'reset' => 0, 'end' => 0, 'current' => 0, 'key' => 0,
    'in_array' => 1, 'array_key_exists' => 1, 'key_exists' => 1, 'array_search' => 1,
    'implode' => 1, 'join' => 1, 'array_merge' => 0, 'array_keys' => 0, 'array_values' => 0,
    'array_map' => 1, 'array_filter' => 0, 'array_column' => 0, 'array_slice' => 0,
    'array_unique' => 0, 'array_sum' => 0, 'array_combine' => 0, 'array_flip' => 0,
    'array_diff' => 0, 'array_intersect' => 0, 'array_reverse' => 0, 'array_push' => 0,
    'sort' => 0, 'usort' => 0, 'asort' => 0, 'ksort' => 0, 'rsort' => 0, 'uasort' => 0,
    'array_shift' => 0, 'array_pop' => 0,
];
$repo = rtrim($argv[1], '/');
$skip = '#/(\.git|\.claude|logs|system|vendor|koolreport|bower_components|plugins?|google-api-php-client|third_party|lib|tests?|user_guide|node_modules|codigo_qr)/#';
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($repo, FilesystemIterator::SKIP_DOTS));
foreach ($it as $f) {
    $p = $f->getPathname();
    if (substr($p, -4) !== '.php' || preg_match($skip, substr($p, strlen($repo)))) continue;
    $t = @token_get_all(file_get_contents($p));
    $n = count($t);
    for ($i = 0; $i < $n; $i++) {
        if (!is_array($t[$i]) || $t[$i][0] !== T_STRING) continue;
        $name = strtolower($t[$i][1]);
        if (!isset($fns[$name])) continue;
        // descartar métodos/funciones declaradas/estáticos
        $j = $i - 1; while ($j >= 0 && is_array($t[$j]) && $t[$j][0] === T_WHITESPACE) $j--;
        if ($j >= 0 && is_array($t[$j]) && in_array($t[$j][0], [T_OBJECT_OPERATOR, T_DOUBLE_COLON, T_FUNCTION, T_NEW, T_NULLSAFE_OBJECT_OPERATOR])) continue;
        $k = $i + 1; while ($k < $n && is_array($t[$k]) && $t[$k][0] === T_WHITESPACE) $k++;
        if ($k >= $n || $t[$k] !== '(') continue;
        // juntar argumentos
        $depth = 0; $args = ['']; $line = $t[$i][2];
        for ($m = $k; $m < $n; $m++) {
            $tok = is_array($t[$m]) ? $t[$m][1] : $t[$m];
            if ($tok === '(' || $tok === '[' || $tok === '{' ) { $depth++; if ($depth === 1) continue; }
            if ($tok === ')' || $tok === ']' || $tok === '}') { $depth--; if ($depth === 0) break; }
            if ($tok === ',' && $depth === 1) { $args[] = ''; continue; }
            $args[count($args) - 1] .= $tok;
        }
        $idx = $fns[$name];
        if (in_array($name, ['implode', 'join']) && count($args) === 1) $idx = 0;
        $a = trim(preg_replace('/\s+/', ' ', isset($args[$idx]) ? $args[$idx] : ''));
        if ($a === '') continue;
        if (preg_match('/^\(array\)|^array\s*\(|^\[|^array_|^explode\s*\(|^str_split|^range\s*\(|^func_get_args|^\$_(POST|GET|SERVER|SESSION|FILES|REQUEST)\b/i', $a)) {
            $r = 'BAJO';
        } elseif (preg_match("/\['data'\]|\[\"data\"\]|->data\b|json_decode|wso2|rest->|->callApi|->result\(|->row\(/i", $a)) {
            $r = 'ALTO';
        } elseif (preg_match('/->|::|\(/', $a)) {
            $r = 'MEDIO';
        } else {
            $r = 'MEDIO-VAR';
        }
        echo $r, "\t", substr($p, strlen($repo) + 1), ':', $line, "\t", $name, "\t", substr($a, 0, 90), "\n";
    }
}
