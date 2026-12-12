"
I load the Moose-PHP repository: Famix-Importer-Core, the abstract importer of a source project into a Famix model (FamixProjectImporter, FamixImportErrorManager), and its tests.

Collaborators: Metacello; BaselineOfFamix (moosetechnology/Famix, groups Core and Minimal) for MooseModel and MooseEntity, loaded only when the image has no Famix (a Moose image already has it).

Groups:
- default, core: Famix-Importer-Core
- tests: core and Famix-Importer-Core-Tests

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
			self definePackages: spec.
			self defineGroups: spec ]
]

{ #category : 'accessing' }
BaselineOfMoosePHP >> customProjectAttributes [
	"Famix is loaded only in an image that does not have it"

	'BaselineOfFamix' asPackageIfAbsent: [ ^ #( #NeedsFamix ) ].
	^ #(  )
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> defineGroups: spec [

	spec
		group: 'default' with: #( 'core' );
		group: 'core' with: #( 'Famix-Importer-Core' );
		group: 'tests' with: #( 'core' 'Famix-Importer-Core-Tests' )
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> definePackages: spec [

	spec
		package: 'Famix-Importer-Core';
		package: 'Famix-Importer-Core-Tests' with: [ spec requires: #( 'Famix-Importer-Core' ) ].
	spec for: #NeedsFamix do: [ spec package: 'Famix-Importer-Core' with: [ spec requires: #( 'Famix' ) ] ]
]

{ #category : 'baselines' }
BaselineOfMoosePHP >> famix: spec [
	"Minimal holds Moose-Core (MooseModel, MooseEntity)"

	spec baseline: 'Famix' with: [
			spec
				loads: #( 'Core' 'Minimal' );
				repository: 'github://moosetechnology/Famix' ]
]
