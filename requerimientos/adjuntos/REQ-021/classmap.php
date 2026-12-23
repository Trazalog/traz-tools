<?php
// uso: php classmap.php <repo> <out.json>
$repo = $argv[1]; $map = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($repo, FilesystemIterator::SKIP_DOTS));
foreach ($it as $f) {
  $p = $f->getPathname();
  if (substr($p,-4)!=='.php' || preg_match('#/(\.git|\.claude|logs|user_guide|tests|vendor/.*/tests?)/#',$p)) continue;
  $src = @file_get_contents($p);
  $ns = preg_match("/^\s*namespace\s+([\\\\\w]+)\s*;/m", $src, $nm) ? strtolower($nm[1])."\\" : "";
  if (preg_match_all('/^\s*(?:abstract\s+|final\s+)?(?:class|interface|trait)\s+(\w+)/mi', $src, $m))
    foreach ($m[1] as $c) { $k=$ns.strtolower($c); if(!isset($map[$k])) $map[$k]=$p; }
}
file_put_contents($argv[2], json_encode($map));
echo count($map), " clases\n";
