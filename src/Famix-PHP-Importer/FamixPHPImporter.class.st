"
I import a PHP project into a FamixPHPModel.

My steps (`#importSteps`):
- ProjectImportGetSourcesStep: the `*.php` files of the source folder, in `sourceFiles`.
- FamixPHPGetASTStep: their ASTs, from nikic/php-parser (installed in `phpParserFolder`), as JSON files of the work folder.
- FamixPHPASTToFamixStep: the FamixPHPModel, built by visiting the ASTs one at a time; the references the visitor could not resolve in `unresolvedReferences`.
- FamixPHPResolveSymbolsStep: the targets of these references, stubs for names declared outside the project.
I am their context: they read and store `sourceFiles`, `famixModel`, `unresolvedReferences`, and use my work folder.

Collaborators: FamixProjectImporter (steps, errors, work folder), my steps.

Invariants:
- `phpParserFolder` holds `vendor/` of nikic/php-parser, installed with `composer install`; by default the `php/` folder of the Moose-PHP repository, where `composer.json` and `composer.lock` fix its version.
- a file that does not parse is an import error of that file; the other files are imported.

Main API:
```st
importer := FamixPHPImporter new.
importer sourceFolder: '/path/to/project'.
model := importer import.
importer errors.
```
- `#phpParserFolder:` to use a parser installed elsewhere
"
Class {
	#name : 'FamixPHPImporter',
	#superclass : 'FamixProjectImporter',
	#instVars : [
		'phpParserFolder',
		'unresolvedReferences'
	],
	#category : 'Famix-PHP-Importer-Importer',
	#package : 'Famix-PHP-Importer',
	#tag : 'Importer'
}

{ #category : 'run' }
FamixPHPImporter >> importSteps [

	^ {
		  (ProjectImportGetSourcesStep extensions: #( 'php' )).
		  FamixPHPGetASTStep new.
		  FamixPHPASTToFamixStep new.
		  FamixPHPResolveSymbolsStep new }
]

{ #category : 'initialization' }
FamixPHPImporter >> initialize [
	"nikic/php-parser is installed with Composer in the php/ folder of the Moose-PHP repository"

	super initialize.
	phpParserFolder := (IceRepository registeredRepositoryIncludingPackage: self class package) location / 'php'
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
FamixPHPImporter >> unresolvedReferences [
	"The FamixPHPUnresolvedReferences of the last import, for symbol resolution"

	^ unresolvedReferences
]

{ #category : 'accessing' }
FamixPHPImporter >> unresolvedReferences: references [

	unresolvedReferences := references
]
