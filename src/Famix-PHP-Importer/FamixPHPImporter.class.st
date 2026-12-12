"
I import a PHP project into a FamixPHPModel.

My steps (`#importSteps`):
- FamixPHPGetASTStep: the PHP files to JSON ASTs, with nikic/php-parser (the script `dumpScript`, the parser in `phpParserFolder`), read into `fileASTs`.
- FamixPHPASTToFamixStep: the FamixPHPModel, built by visiting each AST; the references the visitor could not resolve in `unresolvedReferences`.
- FamixPHPResolveSymbolsStep: the targets of these references, stubs for names declared outside the project.
I am their context: they read and store the slots above.

Collaborators: FamixProjectImporter (steps, errors, files), my steps.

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

{ #category : 'accessing' }
FamixPHPImporter >> fileASTs [

	^ fileASTs
]

{ #category : 'run' }
FamixPHPImporter >> importSteps [

	^ {
		  FamixPHPGetASTStep new.
		  FamixPHPASTToFamixStep new.
		  FamixPHPResolveSymbolsStep new }
]

{ #category : 'initialization' }
FamixPHPImporter >> initialize [
	"The parser is installed with Composer next to the dump script, in the php/ folder of the Moose-PHP repository"

	super initialize.
	dumpScript := (IceRepository registeredRepositoryIncludingPackage: self class package) location / 'php' / 'dump-ast.php'.
	phpParserFolder := dumpScript parent.
	fileASTs := OrderedCollection new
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

{ #category : 'accessing' }
FamixPHPImporter >> unresolvedReferences: references [

	unresolvedReferences := references
]
