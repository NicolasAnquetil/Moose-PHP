"
I test FamixImportErrorManager: recording errors with their context, resuming or abandoning, and stopping on errors.
"
Class {
	#name : 'FamixImportErrorManagerTest',
	#superclass : 'TestCase',
	#instVars : [
		'errorManager'
	],
	#category : 'Famix-Importer-Core-Tests',
	#package : 'Famix-Importer-Core-Tests'
}

{ #category : 'running' }
FamixImportErrorManagerTest >> setUp [

	super setUp.
	errorManager := FamixImportErrorManager new
]

{ #category : 'tests' }
FamixImportErrorManagerTest >> testErrorIsRecordedWithItsContext [

	errorManager enterContext: 'step'.
	errorManager handleErrorsFor: 'file:a.php' running: [ self error: 'boom' ].
	errorManager leaveContext.

	self assert: errorManager errors size equals: 1.
	self assert: errorManager errors first key equals: 'step / file:a.php'.
	self assert: errorManager errors first value messageText equals: 'boom'
]

{ #category : 'tests' }
FamixImportErrorManagerTest >> testHaltIsNotRecorded [

	self should: [ errorManager handleErrorsFor: 'step' running: [ Halt new signal ] ] raise: Halt.
	self assertEmpty: errorManager errors
]

{ #category : 'tests' }
FamixImportErrorManagerTest >> testNoErrorAnswersBlockValue [

	self assert: (errorManager handleErrorsFor: 'step' running: [ 42 ]) equals: 42.
	self assertEmpty: errorManager errors
]

{ #category : 'tests' }
FamixImportErrorManagerTest >> testNonResumableErrorAbandonsBlock [

	| reached |
	reached := false.
	self
		assert: (errorManager handleErrorsFor: 'step' running: [
					 self error: 'boom'.
					 reached := true ])
		equals: nil.
	self deny: reached.
	self assert: errorManager currentContext equals: ''
]

{ #category : 'tests' }
FamixImportErrorManagerTest >> testResumableErrorIsResumed [

	| value |
	value := errorManager handleErrorsFor: 'step' running: [ 1 / 0 ifNil: [ 42 ] ].
	self assert: value equals: 42.
	self assert: errorManager errors size equals: 1
]

{ #category : 'tests' }
FamixImportErrorManagerTest >> testStopOnErrorLetsErrorPass [

	errorManager stopOnError: true.
	self should: [ errorManager handleErrorsFor: 'step' running: [ self error: 'boom' ] ] raise: Error.
	self assertEmpty: errorManager errors
]
