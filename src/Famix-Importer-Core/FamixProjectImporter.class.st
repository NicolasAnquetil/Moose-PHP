"
I am the abstract importer of a source project into a Famix model, whatever its language. I hold what does not depend on the language: the source folder, the file encoding, error management, the run of the import steps, and file helpers. Generalized from FamixFortranImporter.

A subclass gives the steps of its language in `#importSteps`: for instance parse the sources to an AST, turn the AST into Famix (directly, or through an intermediate representation), resolve symbols. Each step is a method of the subclass.

Collaborators:
- FamixImportErrorManager (`errorHandler`): runs each step and records its errors.
- the Famix model of the language (`famixModel`), set by the steps.

Invariants:
- `#import` needs the source folder.
- every step runs inside the error handler: an error in one step is recorded and the import goes on, unless `#stopOnError: true`.

Main API:
```st
importer := FamixPHPImporter new. """"a subclass""""
importer sourceFolder: '/path/to/project/rootdir'.
model := importer import.
importer errors.
```
- `#sourceFolder:` String or FileReference
- `#defaultFileEncoding:` see `ZnCharacterEncoder knownEncodingIdentifiers`
- `#stopOnError:` true to stop at the first error (debugging)
- `#withSanityChecks:` run `#checkEntity:` on every entity after the import

Subclasses define `#importSteps` and may redefine `#checkEntity:`.
"
Class {
	#name : 'FamixProjectImporter',
	#superclass : 'Object',
	#instVars : [
		'famixModel',
		'srcFolder',
		'defaultFileEncoding',
		'errorHandler',
		'withSanityChecks'
	],
	#category : 'Famix-Importer-Core-Importer',
	#package : 'Famix-Importer-Core',
	#tag : 'Importer'
}

{ #category : 'testing' }
FamixProjectImporter class >> isAbstract [

	^ self == FamixProjectImporter
]

{ #category : 'private - files' }
FamixProjectImporter >> appendPath: aPath toParent: aFolder [
	"Answers 'aFolder / aPath' for a relative or absolute aPath, creating the parent folders so that a file can be created there"

	| parent |
	(#( '' '.' '/' ) includes: aPath fullName) ifTrue: [ ^ aFolder ].
	parent := self appendPath: aPath parent toParent: aFolder.
	parent ensureCreateDirectory.
	^ parent / aPath basename
]

{ #category : 'run' }
FamixProjectImporter >> checkEntity: anEntity [
	"Checks anEntity after the import, signalling an error for a problem. No check by default"

	
]

{ #category : 'private - files' }
FamixProjectImporter >> collectFilesIn: aFileReference [
	"Answers the files in aFileReference and its sub-folders, or aFileReference itself if it is a file"

	^ aFileReference isDirectory
		  ifTrue: [ aFileReference children flatCollect: [ :child | self collectFilesIn: child ] ]
		  ifFalse: [ { aFileReference } ]
]

{ #category : 'private - files' }
FamixProjectImporter >> collectFilesIn: aFileReference withExtensions: extensions [

	^ (self collectFilesIn: aFileReference) select: [ :file | extensions includes: file extension ]
]

{ #category : 'private - files' }
FamixProjectImporter >> copy: aPath from: srcFolderReference to: destFolder [
	"Copies aPath, a file under srcFolderReference, to the same relative place under destFolder"

	aPath asFileReference copyTo: (self appendPath: (aPath relativeTo: srcFolderReference) toParent: destFolder)
]

{ #category : 'accessing' }
FamixProjectImporter >> defaultFileEncoding [

	^ defaultFileEncoding
]

{ #category : 'accessing' }
FamixProjectImporter >> defaultFileEncoding: aString [
	"see `ZnCharacterEncoder knownEncodingIdentifiers` for the possible values"

	defaultFileEncoding := aString
]

{ #category : 'private - files' }
FamixProjectImporter >> ensureEmptyFolder: folder [

	folder exists ifTrue: [ folder deleteAll ].
	folder ensureCreateDirectory.
	^ folder
]

{ #category : 'error management' }
FamixProjectImporter >> errorHandler [

	^ errorHandler
]

{ #category : 'error management' }
FamixProjectImporter >> errorHandler: anErrorManager [

	errorHandler := anErrorManager
]

{ #category : 'error management' }
FamixProjectImporter >> errors [

	^ errorHandler errors
]

{ #category : 'accessing' }
FamixProjectImporter >> famixModel [

	^ famixModel
]

{ #category : 'accessing' }
FamixProjectImporter >> famixModel: aModel [

	famixModel := aModel
]

{ #category : 'error management' }
FamixProjectImporter >> hasErrors [

	^ errorHandler isNotEmpty
]

{ #category : 'run' }
FamixProjectImporter >> import [
	"Runs the import steps in order, each in the error handler, and answers the Famix model"

	| steps |
	srcFolder ifNil: [ Warning signal: 'Set source folder first' ].
	steps := self importSteps.
	[ :job |
		job max: steps size.
		steps withIndexDo: [ :step :i |
				job
					title: step key;
					currentValue: i - 1.
				errorHandler handleErrorsFor: step value running: [ self perform: step value ] ] ] asJob run.
	^ famixModel
]

{ #category : 'run' }
FamixProjectImporter >> importSteps [
	"Answers the steps of the import, in order: an Array of label -> selector, each selector a method of the receiver"

	^ self subclassResponsibility
]

{ #category : 'initialization' }
FamixProjectImporter >> initialize [

	super initialize.
	defaultFileEncoding := 'utf8'.
	withSanityChecks := true.
	errorHandler := FamixImportErrorManager new
]

{ #category : 'run' }
FamixProjectImporter >> postImportChecks [
	"A step subclasses may put last in #importSteps"

	withSanityChecks ifFalse: [ ^ self ].
	famixModel entities do: [ :entity | errorHandler handleErrorsFor: entity asString running: [ self checkEntity: entity ] ]
]

{ #category : 'accessing' }
FamixProjectImporter >> sourceFolder [

	^ srcFolder
]

{ #category : 'accessing' }
FamixProjectImporter >> sourceFolder: folder [
	"folder is either a String or a FileReference"

	srcFolder := folder asFileReference
]

{ #category : 'error management' }
FamixProjectImporter >> stopOnError [

	^ errorHandler stop
]

{ #category : 'error management' }
FamixProjectImporter >> stopOnError: aBoolean [

	errorHandler stopOnError: aBoolean
]

{ #category : 'accessing' }
FamixProjectImporter >> withSanityChecks [

	^ withSanityChecks
]

{ #category : 'accessing' }
FamixProjectImporter >> withSanityChecks: aBoolean [

	withSanityChecks := aBoolean
]
