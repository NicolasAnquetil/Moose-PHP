"
I test FamixProjectImporter through FamixTestProjectImporter: the run of the import steps, error recording, sanity checks and the file helpers (on a memory file system).
"
Class {
	#name : 'FamixProjectImporterTest',
	#superclass : 'TestCase',
	#instVars : [
		'importer',
		'fileSystem'
	],
	#category : 'Famix-Importer-Core-Tests',
	#package : 'Famix-Importer-Core-Tests'
}

{ #category : 'running' }
FamixProjectImporterTest >> setUp [

	super setUp.
	fileSystem := FileSystem memory.
	(fileSystem / 'project' / 'sub') ensureCreateDirectory.
	fileSystem / 'project' / 'a.php' writeStreamDo: [ :stream | stream << 'a' ].
	fileSystem / 'project' / 'sub' / 'b.php' writeStreamDo: [ :stream | stream << 'b' ].
	fileSystem / 'project' / 'sub' / 'c.txt' writeStreamDo: [ :stream | stream << 'c' ].
	importer := FamixTestProjectImporter new.
	importer sourceFolder: fileSystem / 'project'
]

{ #category : 'tests' }
FamixProjectImporterTest >> testCollectFilesIn [

	self
		assertCollection: ((importer collectFilesIn: fileSystem / 'project') collect: [ :file | file basename ])
		hasSameElements: #( 'a.php' 'b.php' 'c.txt' )
]

{ #category : 'tests' }
FamixProjectImporterTest >> testCollectFilesInWithExtensions [

	self
		assertCollection:
		((importer collectFilesIn: fileSystem / 'project' withExtensions: #( php )) collect: [ :file | file basename ])
		hasSameElements: #( 'a.php' 'b.php' )
]

{ #category : 'tests' }
FamixProjectImporterTest >> testCopyFromTo [

	importer copy: fileSystem / 'project' / 'sub' / 'b.php' from: fileSystem / 'project' to: fileSystem / 'dest'.
	self assert: (fileSystem / 'dest' / 'sub' / 'b.php') contents equals: 'b'
]

{ #category : 'tests' }
FamixProjectImporterTest >> testEnsureEmptyFolder [

	importer ensureEmptyFolder: fileSystem / 'project'.
	self assert: (fileSystem / 'project') exists.
	self assertEmpty: (fileSystem / 'project') children
]

{ #category : 'tests' }
FamixProjectImporterTest >> testFailingStepIsRecordedAndImportGoesOn [

	importer import.
	self assert: importer hasErrors.
	self assert: importer errors size equals: 1.
	self assert: importer errors first key equals: 'failingStep'
]

{ #category : 'tests' }
FamixProjectImporterTest >> testImportAnswersFamixModel [

	self assert: importer import equals: importer famixModel.
	self assert: importer famixModel entities size equals: 2
]

{ #category : 'tests' }
FamixProjectImporterTest >> testImportRunsStepsInOrder [

	importer import.
	self assert: importer ranSteps asArray equals: #( createModel )
]

{ #category : 'tests' }
FamixProjectImporterTest >> testSanityChecksRecordBadEntities [

	| model |
	model := MooseModel new.
	model add: MooseEntity new.
	importer famixModel: model.
	importer badEntities: model entities.
	importer postImportChecks.
	self assert: importer errors size equals: 1
]

{ #category : 'tests' }
FamixProjectImporterTest >> testSourceFolderAcceptsString [

	importer sourceFolder: '/tmp/project'.
	self assert: importer sourceFolder equals: '/tmp/project' asFileReference
]

{ #category : 'tests' }
FamixProjectImporterTest >> testStopOnError [

	importer stopOnError: true.
	self should: [ importer import ] raise: Error
]

{ #category : 'tests' }
FamixProjectImporterTest >> testWithoutSanityChecks [

	| model |
	model := MooseModel new.
	model add: MooseEntity new.
	importer famixModel: model.
	importer badEntities: model entities.
	importer withSanityChecks: false.
	importer postImportChecks.
	self deny: importer hasErrors
]
