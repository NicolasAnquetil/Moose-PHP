"
I import a PHP project into a FamixPHPModel.

My steps (`#importSteps`):
- PHP to JSON AST: run the PHP script `dumpScript` (`php/dump-ast.php` in the Moose-PHP repository), which parses every `*.php` file of the source folder with nikic/php-parser (version pinned by `php/composer.json` and `php/composer.lock`, installed with `composer install` in `phpParserFolder`, by default that same `php/` folder), names resolved, and writes one JSON AST per file in `tempJsonFolder`.
- Reading JSON AST: read the JSON ASTs into `fileASTs`.
- JSON AST to Famix: create the FamixPHPModel (root folder: the source folder) and visit each AST into it with JsonASTToFamixPHPVisitor, in the error context of its file. There is no intermediate representation.
- Famix symbol resolution: FamixPHPResolver finds the targets of the references the visitor recorded (`unresolvedReferences`), creating stubs for names declared outside the project.

Collaborators: FamixProjectImporter (steps, errors, files), the `php` command, NeoJSONReader, JsonASTToFamixPHPVisitor, FamixPHPResolver, FamixPHPModel.

Invariants:
- `fileASTs` holds associations: source file (FileReference under the source folder) -> its JSON AST (an Array of statement Dictionaries). A file whose JSON cannot be read is left out and its error recorded.
- a failure of the parser command is recorded as an import error, with the parser's output.

Main API:
```st
importer := FamixPHPImporter new.
importer sourceFolder: '/path/to/project'.
model := importer import.
importer errors.
importer fileASTs.
```
- `#phpParserFolder:`, `#dumpScript:` to use another parser installation or script
- `#tempJsonFolder:` where the JSON ASTs go (default `tmpPHPJsonImport/` in the working directory, emptied first)
"
Class {
	#name : 'FamixPHPImporter',
	#superclass : 'FamixProjectImporter',
	#instVars : [
		'phpParserFolder',
		'dumpScript',
		'tempJsonFolder',
		'fileASTs',
		'unresolvedReferences'
	],
	#category : 'Famix-PHP-Importer-Importer',
	#package : 'Famix-PHP-Importer',
	#tag : 'Importer'
}

{ #category : 'constants' }
FamixPHPImporter class >> workingJsonName [

	^ 'tmpPHPJsonImport'
]

{ #category : 'accessing' }
FamixPHPImporter >> dumpScript [

	^ dumpScript
]

{ #category : 'accessing' }
FamixPHPImporter >> dumpScript: file [
	"file is either a String or a FileReference"

	dumpScript := file asFileReference
]

{ #category : 'run' }
FamixPHPImporter >> famixResolve [
	"Finds the targets of the references the visitor recorded"

	(FamixPHPResolver on: famixModel)
		errorHandler: errorHandler;
		resolve: unresolvedReferences
]

{ #category : 'accessing' }
FamixPHPImporter >> fileASTs [

	^ fileASTs
]

{ #category : 'run' }
FamixPHPImporter >> importSteps [

	^ {
		  ('PHP to JSON AST' -> #phpToJsonAST).
		  ('Reading JSON AST' -> #readJsonAST).
		  ('JSON AST to Famix' -> #jsonASTToFamix).
		  ('Famix symbol resolution' -> #famixResolve) }
]

{ #category : 'initialization' }
FamixPHPImporter >> initialize [
	"The parser is installed with Composer next to the dump script, in the php/ folder of the Moose-PHP repository"

	super initialize.
	dumpScript := (IceRepository registeredRepositoryIncludingPackage: self class package) location / 'php' / 'dump-ast.php'.
	phpParserFolder := dumpScript parent.
	fileASTs := OrderedCollection new
]

{ #category : 'run' }
FamixPHPImporter >> jsonASTToFamix [
	"Creates the Famix model and visits the JSON AST of each file into it; keeps the references the visitor could not resolve"

	| visitor |
	famixModel := FamixPHPModel new
		              name: srcFolder basename;
		              rootFolder: srcFolder fullName;
		              yourself.
	visitor := JsonASTToFamixPHPVisitor on: famixModel.
	fileASTs do: [ :fileAST |
		errorHandler handleErrorsFor: 'file:' , fileAST key fullName running: [ visitor visitFile: fileAST key ast: fileAST value ] ].
	unresolvedReferences := visitor unresolvedReferences
]

{ #category : 'accessing' }
FamixPHPImporter >> phpParserFolder [

	^ phpParserFolder
]

{ #category : 'accessing' }
FamixPHPImporter >> phpParserFolder: folder [
	"folder is either a String or a FileReference: where nikic/php-parser is installed (holds vendor/)"

	phpParserFolder := folder asFileReference
]

{ #category : 'run' }
FamixPHPImporter >> phpToJsonAST [
	"Parses every PHP file of the source folder into a JSON AST in tempJsonFolder"

	| log |
	log := self tempJsonFolder parent / (self tempJsonFolder basename , '.log').
	(LibC runCommand: ('php "{1}" "{2}" "{3}" "{4}" > "{5}" 2>&1' format: {
				  dumpScript fullName.
				  phpParserFolder fullName.
				  srcFolder fullName.
				  self tempJsonFolder fullName.
				  log fullName })) = 0 ifFalse: [ self error: 'PHP parser failed: ' , log contents ]
]

{ #category : 'run' }
FamixPHPImporter >> readJsonAST [
	"Reads the JSON ASTs into fileASTs"

	(self collectFilesIn: self tempJsonFolder withExtensions: #( json )) do: [ :jsonFile |
			(errorHandler handleErrorsFor: 'file:' , jsonFile fullName running: [ NeoJSONReader fromString: jsonFile contents ]) ifNotNil: [
				:ast | fileASTs add: (self sourceFileOf: jsonFile) -> ast ] ]
]

{ #category : 'private - files' }
FamixPHPImporter >> sourceFileOf: jsonFile [
	"jsonFile is <tempJsonFolder>/<path>.php.json for the source file <srcFolder>/<path>.php"

	^ (srcFolder resolve: (jsonFile relativeTo: self tempJsonFolder)) withoutExtension
]

{ #category : 'accessing' }
FamixPHPImporter >> tempJsonFolder [

	^ tempJsonFolder ifNil: [ tempJsonFolder := self ensureEmptyFolder: self class workingJsonName asFileReference ]
]

{ #category : 'accessing' }
FamixPHPImporter >> tempJsonFolder: folder [
	"folder is either a String or a FileReference; it is emptied"

	tempJsonFolder := self ensureEmptyFolder: folder asFileReference
]

{ #category : 'accessing' }
FamixPHPImporter >> unresolvedReferences [
	"The FamixPHPUnresolvedReferences of the last import, for symbol resolution"

	^ unresolvedReferences
]
