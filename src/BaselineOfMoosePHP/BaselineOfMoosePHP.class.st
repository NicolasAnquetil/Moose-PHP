"
I load the Moose-PHP repository: Famix-PHP-Importer, the importer of PHP projects into FamixPHP models (with nikic/php-parser and `php/dump-ast.php`, see FamixPHPImporter), and its tests.

Collaborators: Metacello; BaselineOfExternalParserImporter (moosetechnology/ExternalParserImporter), whose FamixProjectImporter FamixPHPImporter subclasses; BaselineOfFamixPHP (NicolasAnquetil/Famix-PHP), the PHP meta-model; BaselineOfNeoJSON (svenvc/NeoJSON), loaded only when the image has none (a Moose image has it). Famix comes with the first two.

Invariants:
- NeoJSON is a dependency only in an image without BaselineOfNeoJSON (attribute #NeedsNeoJSON).
- ExternalParserImporter and FamixPHP are loaded from the head of their branch: no versions are tagged yet.
- the PHP parser is not loaded by Metacello: it is installed with `composer install` in `php/` (README).

Groups:
- default: Famix-PHP-Importer
- tests: default and Famix-PHP-Importer-Tests

Main API:
```st
Metacello new
	baseline: 'MoosePHP';
	repository: 'github://NicolasAnquetil/Moose-PHP:main/src';
	load.
```
"
Class {
	#name : 'BaselineOfMoosePHP',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfMoosePHP',
	#package : 'BaselineOfMoosePHP'
}

{ #category : 'baselines' }
BaselineOfMoosePHP >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec for: #NeedsNeoJSON do: [ self neoJSON: spec ].
			self externalParserImporter: spec.
			self famixPHP: spec.
			self definePackages: spec.
			self defineGroups: spec ]
]

{ #category : 'accessing' }
BaselineOfMoosePHP >> customProjectAttributes [
	"NeoJSON is loaded only in an image that does not have it"

	'BaselineOfNeoJSON' asPackageIfAbsent: [ ^ #( #NeedsNeoJSON ) ].
	^ #(  )
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> defineGroups: spec [

	spec
		group: 'default' with: #( 'Famix-PHP-Importer' );
		group: 'tests' with: #( 'default' 'Famix-PHP-Importer-Tests' )
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> definePackages: spec [

	spec
		package: 'Famix-PHP-Importer' with: [ spec requires: #( 'ExternalParserImporter' 'FamixPHP' ) ];
		package: 'Famix-PHP-Importer-Tests' with: [ spec requires: #( 'Famix-PHP-Importer' ) ].
	spec for: #NeedsNeoJSON do: [ spec package: 'Famix-PHP-Importer' with: [ spec requires: #( 'NeoJSON' ) ] ]
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> externalParserImporter: spec [
	"FamixProjectImporter, the superclass of FamixPHPImporter"

	spec baseline: 'ExternalParserImporter' with: [ spec repository: 'github://moosetechnology/ExternalParserImporter:master/src' ]
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> famixPHP: spec [
	"The Famix meta-model of PHP"

	spec baseline: 'FamixPHP' with: [ spec repository: 'github://NicolasAnquetil/Famix-PHP:master/src' ]
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> neoJSON: spec [
	"FamixPHPImporter reads the JSON ASTs with NeoJSONReader"

	spec baseline: 'NeoJSON' with: [ spec repository: 'github://svenvc/NeoJSON/repository' ]
]
