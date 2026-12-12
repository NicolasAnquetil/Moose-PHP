"
I load the Moose-PHP repository: the importer of PHP projects into Famix models. Famix-Importer-Core is the language-independent importer (FamixProjectImporter, FamixImportErrorManager); Famix-PHP-Importer builds FamixPHP models from the PHP sources (with nikic/php-parser and `php/dump-ast.php`, see FamixPHPImporter).

Collaborators: Metacello; BaselineOfFamixPHP (NicolasAnquetil/Famix-PHP), the PHP meta-model I depend on; BaselineOfFamix (moosetechnology/Famix, groups Core and Minimal) and BaselineOfNeoJSON (svenvc/NeoJSON), loaded only when the image has none (a Moose image has both).

Groups:
- default: core and php
- core: Famix-Importer-Core
- php: Famix-PHP-Importer (with FamixPHP)
- tests: default and both test packages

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
			spec for: #NeedsFamix do: [ self famix: spec ].
			spec for: #NeedsNeoJSON do: [ self neoJSON: spec ].
			self famixPHP: spec.
			self definePackages: spec.
			self defineGroups: spec ]
]

{ #category : 'accessing' }
BaselineOfMoosePHP >> customProjectAttributes [
	"Famix and NeoJSON are loaded only in an image that does not have them"

	| attributes |
	attributes := OrderedCollection new.
	'BaselineOfFamix' asPackageIfAbsent: [ attributes add: #NeedsFamix ].
	'BaselineOfNeoJSON' asPackageIfAbsent: [ attributes add: #NeedsNeoJSON ].
	^ attributes asArray
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> defineGroups: spec [

	spec
		group: 'default' with: #( 'core' 'php' );
		group: 'core' with: #( 'Famix-Importer-Core' );
		group: 'php' with: #( 'Famix-PHP-Importer' );
		group: 'tests' with: #( 'default' 'Famix-Importer-Core-Tests' 'Famix-PHP-Importer-Tests' )
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> definePackages: spec [

	spec
		package: 'Famix-Importer-Core';
		package: 'Famix-Importer-Core-Tests' with: [ spec requires: #( 'Famix-Importer-Core' ) ];
		package: 'Famix-PHP-Importer' with: [ spec requires: #( 'Famix-Importer-Core' 'FamixPHP' ) ];
		package: 'Famix-PHP-Importer-Tests' with: [ spec requires: #( 'Famix-PHP-Importer' ) ].
	spec for: #NeedsFamix do: [ spec package: 'Famix-Importer-Core' with: [ spec requires: #( 'Famix' ) ] ].
	spec for: #NeedsNeoJSON do: [ spec package: 'Famix-PHP-Importer' with: [ spec requires: #( 'NeoJSON' ) ] ]
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> famix: spec [
	"Minimal holds Moose-Core (MooseModel, MooseEntity)"

	spec baseline: 'Famix' with: [
			spec
				loads: #( 'Core' 'Minimal' );
				repository: 'github://moosetechnology/Famix' ]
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
