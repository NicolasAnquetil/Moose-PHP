"
I get the ASTs of the PHP source files: I write the list of the importer's `sourceFiles` in its work folder, then run nikic/php-parser on it in one `php -r` process (the PHP code is `#phpCode`; the parser is installed in the importer's `phpParserFolder`). For the file on line i of the list, the parser writes its AST, names resolved, as compact JSON in `<i>.json` of the work folder, or what went wrong in `<i>.error`.

Collaborators: FamixPHPImporter (my context: `sourceFiles`, `workFolder`, `phpParserFolder`), the `php` command; FamixPHPASTToFamixStep reads the files I write (`#astFileAt:in:`, `#errorFileAt:in:` on my class side).

Invariants:
- one process for all the files: starting PHP and loading the parser for each file would cost about 67 ms per file.
- a file that does not parse does not stop the others: its `.error` file is recorded by the next step, for that file.
- a failure of the command itself (no `php`, no parser) is an error of this step, with what the command printed (`php.log` in the work folder).
- `#phpCode` holds no single quote: the shell quotes it with them.

Main API: in FamixPHPImporter>>#importSteps, after ProjectImportGetSourcesStep; `#runOn: anImporter`. Class side, the files I write in the work folder: `#astFileAt:in:`, `#errorFileAt:in:`, `#sourceListName`, `#logName`.
"
Class {
	#name : 'FamixPHPGetASTStep',
	#superclass : 'ProjectImportGetASTStep',
	#category : 'Famix-PHP-Importer-Steps',
	#package : 'Famix-PHP-Importer',
	#tag : 'Steps'
}

{ #category : 'files' }
FamixPHPGetASTStep class >> astFileAt: anIndex in: aFolder [
	"The AST of the source file on line anIndex of the list"

	^ aFolder / (anIndex printString , '.json')
]

{ #category : 'files' }
FamixPHPGetASTStep class >> errorFileAt: anIndex in: aFolder [
	"What went wrong parsing the source file on line anIndex of the list"

	^ aFolder / (anIndex printString , '.error')
]

{ #category : 'files' }
FamixPHPGetASTStep class >> logName [
	"What the parser command printed, in the work folder"

	^ 'php.log'
]

{ #category : 'files' }
FamixPHPGetASTStep class >> sourceListName [
	"The list of the source files given to the parser, in the work folder"

	^ 'sources.txt'
]

{ #category : 'private' }
FamixPHPGetASTStep >> phpCode [
	"Run by php -r with three arguments: the autoloader of nikic/php-parser, the list of the source files (one path per line), the output folder. For the file on line i of the list, writes its AST (names resolved, compact JSON) in <i>.json, or what went wrong in <i>.error. No single quote: the shell quotes the code with them"

	^ 'require $argv[1];
$parser = (new PhpParser\ParserFactory())->createForNewestSupportedVersion();
foreach (file($argv[2], FILE_IGNORE_NEW_LINES) as $i => $path) {
    $out = $argv[3] . "/" . ($i + 1);
    try {
        $ast = (new PhpParser\NodeTraverser(new PhpParser\NodeVisitor\NameResolver()))->traverse($parser->parse(file_get_contents($path)));
        file_put_contents("$out.json", json_encode($ast, JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE | JSON_THROW_ON_ERROR));
    } catch (Throwable $e) {
        file_put_contents("$out.error", $e->getMessage());
    }
}'
]

{ #category : 'running' }
FamixPHPGetASTStep >> runOn: anImporter [
	"Writes the list of the source files in the work folder and runs the parser on it, in one php process"

	| folder |
	folder := anImporter workFolder.
	folder / self class sourceListName writeStreamDo: [ :stream |
		anImporter sourceFiles do: [ :file | stream << file fullName ] separatedBy: [ stream lf ] ].
	(LibC runCommand: ('php -r ''{1}'' "{2}" "{3}" "{4}" > "{5}" 2>&1' format: {
				  self phpCode.
				  (anImporter phpParserFolder / 'vendor' / 'autoload.php') fullName.
				  (folder / self class sourceListName) fullName.
				  folder fullName.
				  (folder / self class logName) fullName })) = 0
		ifFalse: [ self error: 'PHP parser failed: ' , (folder / self class logName) contents ]
]
