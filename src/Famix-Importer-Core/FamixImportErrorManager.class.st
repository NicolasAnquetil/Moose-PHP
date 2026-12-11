"
I record the errors raised while a project is imported, so that the import can go on and report them all at the end.

Collaborators: a FamixProjectImporter runs each import step through me (`#handleErrorsFor:running:`); importer code tells me where it is with `#enterContext:` / `#leaveContext` (a file, an entity…), so that each error is recorded with that context.

Invariants:
- `errors` holds associations: context path (contexts joined by ' / ') -> exception.
- each `#enterContext:` is matched by a `#leaveContext`.
- Halts are never recorded: they always reach the debugger.

Main API:
- `#handleErrorsFor:running:` runs a block in a context, records its errors and resumes them
- `#enterContext:` / `#leaveContext`, `#enterFile:` / `#leaveFile`
- `#stopOnError:` true to let errors pass instead of recording them (debugging)
- `#errors`, `#isEmpty`, `#isNotEmpty`
"
Class {
	#name : 'FamixImportErrorManager',
	#superclass : 'Object',
	#instVars : [
		'contexts',
		'errors',
		'stop'
	],
	#category : 'Famix-Importer-Core-Importer',
	#package : 'Famix-Importer-Core',
	#tag : 'Importer'
}

{ #category : 'accessing' }
FamixImportErrorManager >> currentContext [

	^ String streamContents: [ :stream | contexts do: [ :context | stream << context ] separatedBy: [ stream << ' / ' ] ]
]

{ #category : 'context' }
FamixImportErrorManager >> enterContext: aString [

	contexts addLast: aString
]

{ #category : 'context' }
FamixImportErrorManager >> enterFile: aFilename [

	self enterContext: 'file:' , aFilename
]

{ #category : 'accessing' }
FamixImportErrorManager >> errors [

	^ errors
]

{ #category : 'api' }
FamixImportErrorManager >> handleErrorsFor: context running: aBlock [
	"Runs aBlock in context and records its errors. A resumable error is resumed; any other abandons aBlock, which answers nil. Answers the value of aBlock"

	self enterContext: context.
	^ [
		  [ aBlock value ]
			  on: Error
			  do: [ :err |
					  self recordError: err.
					  err isResumable
						  ifTrue: [ err resume ]
						  ifFalse: [ err return: nil ] ] ] ensure: [ self leaveContext ]
]

{ #category : 'initialization' }
FamixImportErrorManager >> initialize [

	super initialize.
	errors := OrderedCollection new.
	contexts := OrderedCollection new.
	stop := false
]

{ #category : 'testing' }
FamixImportErrorManager >> isEmpty [

	^ errors isEmpty
]

{ #category : 'testing' }
FamixImportErrorManager >> isNotEmpty [

	^ errors isNotEmpty
]

{ #category : 'context' }
FamixImportErrorManager >> leaveContext [

	contexts removeLast
]

{ #category : 'context' }
FamixImportErrorManager >> leaveFile [

	self leaveContext
]

{ #category : 'api' }
FamixImportErrorManager >> recordError: anException [
	"Records anException in the current context, or lets it pass when stopping on errors"

	stop ifTrue: [ anException pass ].
	errors add: self currentContext -> anException
]

{ #category : 'accessing' }
FamixImportErrorManager >> stop [

	^ stop
]

{ #category : 'accessing' }
FamixImportErrorManager >> stopOnError: aBoolean [

	stop := aBoolean
]
