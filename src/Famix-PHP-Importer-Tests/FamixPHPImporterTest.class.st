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
	importer sourceFolder: workFolder / 'project'.
	importer tempJsonFolder: workFolder / 'json'
]

{ #category : 'running' }
FamixPHPImporterTest >> tearDown [

	workFolder deleteAll.
	super tearDown
]

{ #category : 'tests' }
FamixPHPImporterTest >> testImportCreatesFamixPHPModel [

	importer import.
	self assert: importer famixModel class equals: FamixPHPModel.
	self assert: importer famixModel name equals: 'project'
]

{ #category : 'tests' }
FamixPHPImporterTest >> testImportReadsOneASTPerSourceFile [

	importer import.
	self deny: importer hasErrors.
	self assertCollection: (importer fileASTs collect: [ :fileAST | fileAST key ]) hasSameElements: {
			(workFolder / 'project' / 'index.php').
			(workFolder / 'project' / 'Model' / 'User.php') }
]

{ #category : 'tests' }
FamixPHPImporterTest >> testNamesAreResolved [

	| classNode |
	importer import.
	classNode := ((importer fileASTs detect: [ :fileAST | fileAST key basename = 'User.php' ]) value first at: 'stmts') first.
	self assert: (classNode at: 'nodeType') equals: 'Stmt_Class'.
	self assert: ((classNode at: 'extends') at: 'name') equals: 'App\Model\Base'
]

{ #category : 'tests' }
FamixPHPImporterTest >> testParserFailureIsRecorded [

	importer dumpScript: workFolder / 'missing.php'.
	importer import.
	self assert: importer errors size equals: 1.
	self assert: importer errors first key equals: FamixPHPGetASTStep new description
]

{ #category : 'tests' }
FamixPHPImporterTest >> testUnreadableJSONIsRecordedInItsFile [

	importer tempJsonFolder / 'bad.php.json' writeStreamDo: [ :stream | stream << '[ not json' ].
	FamixPHPGetASTStep new readJsonASTsOf: importer.
	self assertEmpty: importer fileASTs.
	self assert: importer errors size equals: 1.
	self assert: (importer errors first key endsWith: 'bad.php.json')
]
