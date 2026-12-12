"
I am the superclass of the tests that import small PHP sources through FamixPHPImporter (the real PHP parser: needs `php` and nikic/php-parser), in a temporary project folder deleted after each test.

Main API for tests:
- `#import:` imports one PHP source (without its `<?php` line) as test.php, with the other files already written in the project, and checks that the import recorded no error; `#importAllowingErrors:` does not check
- `#addFile:source:` writes another file of the project before the import
- `#entityNamed:ofType:` finds one entity in `model`
"
Class {
	#name : 'FamixPHPAbstractImportTest',
	#superclass : 'TestCase',
	#instVars : [
		'workFolder',
		'importer',
		'model'
	],
	#category : 'Famix-PHP-Importer-Tests',
	#package : 'Famix-PHP-Importer-Tests'
}

{ #category : 'testing' }
FamixPHPAbstractImportTest class >> isAbstract [

	^ self == FamixPHPAbstractImportTest
]

{ #category : 'helpers' }
FamixPHPAbstractImportTest >> addFile: aRelativePath source: phpSource [
	"phpSource without its <?php line"

	(workFolder / 'project' / aRelativePath) ensureCreateFile writeStreamDo: [ :stream | stream << '<?php' << String lf << phpSource ]
]

{ #category : 'helpers' }
FamixPHPAbstractImportTest >> entityNamed: aName ofType: aFamixClass [

	^ (model allWithType: aFamixClass) detect: [ :entity | entity name = aName ]
]

{ #category : 'helpers' }
FamixPHPAbstractImportTest >> import: phpSource [

	self importAllowingErrors: phpSource.
	self deny: importer hasErrors
]

{ #category : 'helpers' }
FamixPHPAbstractImportTest >> importAllowingErrors: phpSource [

	self addFile: 'test.php' source: phpSource.
	importer := FamixPHPImporter new
		            sourceFolder: workFolder / 'project';
		            tempJsonFolder: workFolder / 'json';
		            yourself.
	model := importer import
]

{ #category : 'running' }
FamixPHPAbstractImportTest >> setUp [

	super setUp.
	workFolder := (FileLocator temp / (self className , '-' , UUID new asString)) asFileReference.
	(workFolder / 'project') ensureCreateDirectory
]

{ #category : 'running' }
FamixPHPAbstractImportTest >> tearDown [

	workFolder deleteAll.
	super tearDown
]
