"
I get the ASTs of the PHP files: I run the PHP script `dumpScript` of the importer, which parses every `*.php` file of the source folder with nikic/php-parser (names resolved) and writes one JSON AST per file in the importer's `tempJsonFolder`, then I read them into the importer's `fileASTs`.

Collaborators: FamixPHPImporter (my context: `dumpScript`, `phpParserFolder`, `sourceFolder`, `tempJsonFolder`, `fileASTs`, `errorHandler`), the `php` command, NeoJSONReader.

Invariants:
- a failure of the parser command is an error of this step, with the parser's output.
- a JSON file that cannot be read is recorded as an error of its file and left out.
"
Class {
	#name : 'FamixPHPGetASTStep',
	#superclass : 'ProjectImportGetASTStep',
	#category : 'Famix-PHP-Importer-Steps',
	#package : 'Famix-PHP-Importer',
	#tag : 'Steps'
}

{ #category : 'private' }
FamixPHPGetASTStep >> parseSourcesOf: anImporter [
	"Parses every PHP file of the source folder into a JSON AST in the temporary JSON folder"

	| jsonFolder log |
	jsonFolder := anImporter tempJsonFolder.
	log := jsonFolder parent / (jsonFolder basename , '.log').
	(LibC runCommand: ('php "{1}" "{2}" "{3}" "{4}" > "{5}" 2>&1' format: {
				  anImporter dumpScript fullName.
				  anImporter phpParserFolder fullName.
				  anImporter sourceFolder fullName.
				  jsonFolder fullName.
				  log fullName })) = 0 ifFalse: [ self error: 'PHP parser failed: ' , log contents ]
]

{ #category : 'private' }
FamixPHPGetASTStep >> readJsonASTsOf: anImporter [
	"Reads the JSON ASTs into the importer's fileASTs"

	(anImporter collectFilesIn: anImporter tempJsonFolder withExtensions: #( json )) do: [ :jsonFile |
			(anImporter errorHandler handleErrorsFor: 'file:' , jsonFile fullName running: [ NeoJSONReader fromString: jsonFile contents ])
				ifNotNil: [ :ast | anImporter fileASTs add: (self sourceFileOf: jsonFile in: anImporter) -> ast ] ]
]

{ #category : 'running' }
FamixPHPGetASTStep >> runOn: anImporter [

	self parseSourcesOf: anImporter.
	self readJsonASTsOf: anImporter
]

{ #category : 'private' }
FamixPHPGetASTStep >> sourceFileOf: jsonFile in: anImporter [
	"jsonFile is <tempJsonFolder>/<path>.php.json for the source file <sourceFolder>/<path>.php"

	^ (anImporter sourceFolder resolve: (jsonFile relativeTo: anImporter tempJsonFolder)) withoutExtension
]
