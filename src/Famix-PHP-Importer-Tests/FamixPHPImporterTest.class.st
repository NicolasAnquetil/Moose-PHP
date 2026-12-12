"
I test FamixPHPImporter on a small PHP project written in a temporary folder: parsing to JSON ASTs with the real PHP parser (needs `php` and nikic/php-parser), reading them, and recording errors.
"
Class {
	#name : 'FamixPHPImporterTest',
	#superclass : 'TestCase',
	#instVars : [
		'importer',
		'workFolder'
	],
	#category : 'Famix-PHP-Importer-Tests',
	#package : 'Famix-PHP-Importer-Tests'
}

{ #category : 'helpers' }
FamixPHPImporterTest >> entityNamed: aName ofType: aFamixClass [

	^ (importer famixModel allWithType: aFamixClass) detect: [ :entity | entity name = aName ]
]

{ #category : 'running' }
FamixPHPImporterTest >> setUp [

	super setUp.
	workFolder := (FileLocator temp / ('FamixPHPImporterTest-' , UUID new asString)) asFileReference.
	(workFolder / 'project' / 'Model') ensureCreateDirectory.
	workFolder / 'project' / 'index.php' writeStreamDo: [ :stream |
			stream << '<?php
function hello() { return 1; }
' ].
	workFolder / 'project' / 'Model' / 'User.php' writeStreamDo: [ :stream |
			stream << '<?php
namespace App\Model;
class User extends Base {}
' ].
	importer := FamixPHPImporter new.
	importer sourceFolder: workFolder / 'project'
]

{ #category : 'running' }
FamixPHPImporterTest >> tearDown [

	workFolder deleteAll.
	super tearDown
]

{ #category : 'tests' }
FamixPHPImporterTest >> testEachASTIsVisitedWithItsSourceFile [

	importer import.
	self deny: importer hasErrors.
	self assertCollection: importer sourceFiles hasSameElements: {
			(workFolder / 'project' / 'index.php').
			(workFolder / 'project' / 'Model' / 'User.php') }.
	self assert: (self entityNamed: 'hello' ofType: FamixPHPFunction) sourceAnchor fileName equals: 'index.php'.
	self assert: (self entityNamed: 'User' ofType: FamixPHPClass) sourceAnchor fileName equals: 'Model/User.php'
]

{ #category : 'tests' }
FamixPHPImporterTest >> testImportCreatesFamixPHPModel [

	importer import.
	self assert: importer famixModel class equals: FamixPHPModel.
	self assert: importer famixModel name equals: 'project'
]

{ #category : 'tests' }
FamixPHPImporterTest >> testNamesAreResolved [

	importer import.
	self assert: (self entityNamed: 'User' ofType: FamixPHPClass) superclass mooseName equals: 'App.Model.Base'
]

{ #category : 'tests' }
FamixPHPImporterTest >> testParserFailureIsRecorded [

	importer phpParserFolder: workFolder / 'missing'.
	importer import.
	self assert: importer errors first key equals: FamixPHPGetASTStep new description
]

{ #category : 'tests' }
FamixPHPImporterTest >> testSyntaxErrorIsRecordedForItsFile [

	| badFile |
	badFile := workFolder / 'project' / 'bad.php'.
	badFile writeStreamDo: [ :stream |
			stream << '<?php
function (' ].
	importer import.
	self assert: importer errors size equals: 1.
	self assert: importer errors first key equals: ('{1} / file:{2}' format: {
				 FamixPHPASTToFamixStep new description.
				 badFile fullName }).
	self assert: (self entityNamed: 'hello' ofType: FamixPHPFunction) isNotNil.
	self assert: (self entityNamed: 'User' ofType: FamixPHPClass) isNotNil
]
