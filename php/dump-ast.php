<?php
// Dump the AST of every .php file under a folder as JSON, one file per source file,
// names resolved with NameResolver. Usage: php dump-ast.php <php-parser dir> <source dir> <output dir>
require $argv[1] . '/vendor/autoload.php';

use PhpParser\ParserFactory;
use PhpParser\NodeTraverser;
use PhpParser\NodeVisitor\NameResolver;

$root = realpath($argv[2]);
$out = $argv[3];
$parser = (new ParserFactory())->createForNewestSupportedVersion();
$files = new RegexIterator(
    new RecursiveIteratorIterator(new RecursiveDirectoryIterator($root, FilesystemIterator::SKIP_DOTS)),
    '/\.php$/');

$count = 0;
foreach ($files as $file) {
    $path = substr($file->getPathname(), strlen($root) + 1);
    $ast = (new NodeTraverser(new NameResolver()))->traverse($parser->parse(file_get_contents($file->getPathname())));
    $target = "$out/$path.json";
    @mkdir(dirname($target), 0775, true);
    file_put_contents($target, json_encode($ast, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));
    $count++;
}
echo "$count files dumped to $out\n";
