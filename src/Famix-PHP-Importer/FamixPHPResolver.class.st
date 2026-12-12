"
I resolve the references the AST visitor could not: I find the entity each FamixPHPUnresolvedReference names and set it as the target of its association.

- A name (type, function, constant): looked up by fully qualified name among the declarations of the model; the names of a reference are tried in order (namespaced function, then global). Class, interface, trait, enum, function and namespace names are case-insensitive, constant names are not. 'self' and 'static' are the class of the context, 'parent' its superclass.
- A member of a known type (X::m(), self::C, $this->p): looked up in the type, then in the types of its `#superTypesForLookup` (traits, superclass, interfaces), recursively.
- A member of an unknown type ($o->m(), $o->p): every method, or attribute, of that name is a candidate.
- Not found: a name becomes a stub entity (isStub), in stub namespaces when needed (vendor code, PHP built-ins); a member not found in a type that has a stub among its ancestors becomes a stub member of the first stub ancestor. A member not found otherwise is an error, recorded by the error handler in the context of the reference, and the reference stays unresolved.

Collaborators: FamixPHPImporter (step 'Famix symbol resolution'), FamixPHPUnresolvedReference, FamixImportErrorManager, FamixPHPModel.

Invariants:
- inheritances, trait usages and implementations are resolved before the other references, so that member lookup and 'parent' can follow them.
- `declarations` maps each kind of declared entity (Famix class) to a Dictionary: lookup key -> entity; stubs are added to it when created, so that a name gets one stub.

Main API:
```st
(FamixPHPResolver on: aFamixPHPModel)
	errorHandler: anErrorManager;
	resolve: unresolvedReferences.
```
"
Class {
	#name : 'FamixPHPResolver',
	#superclass : 'Object',
	#instVars : [
		'model',
		'errorHandler',
		'declarations',
		'namespaces',
		'methodsByName',
		'attributesByName'
	],
	#category : 'Famix-PHP-Importer-Resolution',
	#package : 'Famix-PHP-Importer',
	#tag : 'Resolution'
}

{ #category : 'instance creation' }
FamixPHPResolver class >> on: aFamixPHPModel [

	^ self new model: aFamixPHPModel
]

{ #category : 'private - resolution' }
FamixPHPResolver >> addLookupChainOf: aType to: chain [

	(chain includes: aType) ifTrue: [ ^ self ].
	chain add: aType.
	aType superTypesForLookup do: [ :superType | self addLookupChainOf: superType to: chain ]
]

{ #category : 'private - indexes' }
FamixPHPResolver >> buildIndexes [

	declarations := Dictionary new.
	self declarationKinds do: [ :kind |
			declarations at: kind put: Dictionary new.
			(self declarationsOfKind: kind) do: [ :entity | self declare: entity ] ].
	namespaces := Dictionary new.
	(model allWithType: FamixPHPNamespace) do: [ :namespace |
		namespaces at: (self qualifiedNameOfNamespace: namespace) asLowercase put: namespace ].
	methodsByName := (model allWithType: FamixPHPMethod) groupedBy: [ :method | method name asLowercase ].
	attributesByName := (model allWithType: FamixPHPAttribute) groupedBy: [ :attribute | attribute name ]
]

{ #category : 'accessing' }
FamixPHPResolver >> declarationKinds [
	"The kinds of entities found by their qualified name"

	^ {
		  FamixPHPClass.
		  FamixPHPInterface.
		  FamixPHPTrait.
		  FamixPHPEnum.
		  FamixPHPFunction.
		  FamixPHPGlobalVariable }
]

{ #category : 'private - indexes' }
FamixPHPResolver >> declarationsOfKind: aFamixClass [
	"The entities of the model found by their qualified name: closures have none"

	| entities |
	entities := model allWithType: aFamixClass.
	^ aFamixClass = FamixPHPFunction
		  ifTrue: [ entities reject: [ :function | function isClosure ] ]
		  ifFalse: [ entities ]
]

{ #category : 'private - indexes' }
FamixPHPResolver >> declare: anEntity [

	(declarations at: anEntity class) at: (self keyOf: (self qualifiedNameOf: anEntity) kind: anEntity class) put: anEntity
]

{ #category : 'private - resolution' }
FamixPHPResolver >> entityNamed: names kinds: famixClasses context: anEntity [
	"The first of names declared with one of famixClasses, or a stub for the last name. 'self' and 'static' are the type of anEntity, 'parent' its superclass"

	(#( 'self' 'static' ) includes: names first asLowercase) ifTrue: [ ^ self typeOf: anEntity ].
	names first asLowercase = 'parent' ifTrue: [ ^ (self typeOf: anEntity) superclass ].
	names do: [ :name |
		famixClasses do: [ :kind | (declarations at: kind) at: (self keyOf: name kind: kind) ifPresent: [ :entity | ^ entity ] ] ].
	^ self stubNamed: names last kind: famixClasses first
]

{ #category : 'accessing' }
FamixPHPResolver >> errorHandler: anErrorManager [

	errorHandler := anErrorManager
]

{ #category : 'private - resolution' }
FamixPHPResolver >> inResolutionOrder: unresolvedReferences [
	"Inheritances, trait usages and implementations first: member lookup and 'parent' follow them"

	| first |
	first := {
		         FamixPHPInheritance.
		         FamixPHPTraitUsage.
		         FamixPHPImplementation }.
	^ (unresolvedReferences select: [ :reference | first includes: reference association class ])
	  , (unresolvedReferences reject: [ :reference | first includes: reference association class ])
]

{ #category : 'private - indexes' }
FamixPHPResolver >> keyOf: aName kind: aFamixClass [
	"Constant names are case-sensitive, the others are not"

	^ aFamixClass = FamixPHPGlobalVariable
		  ifTrue: [ aName ]
		  ifFalse: [ aName asLowercase ]
]

{ #category : 'private - resolution' }
FamixPHPResolver >> lookupChainOf: aType [
	"aType, then the types it inherits from, depth first, each once"

	| chain |
	chain := OrderedCollection new.
	self addLookupChainOf: aType to: chain.
	^ chain
]

{ #category : 'private - resolution' }
FamixPHPResolver >> member: aName kinds: famixClasses in: aType [
	"The member aName of aType or of the types it inherits from. Not found: a stub in the first stub ancestor, an error if there is none"

	| chain |
	chain := self lookupChainOf: aType.
	chain do: [ :type |
			type containedEntities
				detect: [ :member |
				(famixClasses includes: member class) and: [ self memberName: member name matches: aName kinds: famixClasses ] ]
				ifFound: [ :member | ^ member ] ].
	^ chain
		  detect: [ :type | type isStub ]
		  ifFound: [ :stubType | self stubMember: aName kind: famixClasses first in: stubType ]
		  ifNone: [
				  self error: ('No member {1} in {2}' format: {
							   aName.
							   aType mooseName }) ]
]

{ #category : 'private - resolution' }
FamixPHPResolver >> memberName: aMemberName matches: aName kinds: famixClasses [
	"Method names are case-insensitive, attribute and constant names are not"

	^ (famixClasses includes: FamixPHPMethod)
		  ifTrue: [ aMemberName sameAs: aName ]
		  ifFalse: [ aMemberName = aName ]
]

{ #category : 'accessing' }
FamixPHPResolver >> model: aFamixPHPModel [

	model := aFamixPHPModel
]

{ #category : 'private - stubs' }
FamixPHPResolver >> namespaceNamed: aQualifiedName [
	"The namespace aQualifiedName, a stub if the model has none"

	^ namespaces at: aQualifiedName asLowercase ifAbsentPut: [
			  | segments namespace |
			  segments := $\ split: aQualifiedName.
			  namespace := self newStub: FamixPHPNamespace named: segments last.
			  segments size > 1 ifTrue: [ namespace parentPackage: (self namespaceNamed: ($\ join: segments allButLast)) ].
			  namespace ]
]

{ #category : 'private - stubs' }
FamixPHPResolver >> newStub: aFamixClass named: aName [

	| stub |
	stub := aFamixClass new
		        name: aName;
		        isStub: true;
		        yourself.
	model add: stub.
	^ stub
]

{ #category : 'private - indexes' }
FamixPHPResolver >> qualifiedNameOf: anEntity [
	"App\Model\User for the class User in the namespace App\Model"

	^ anEntity containers
		  ifEmpty: [ anEntity name ]
		  ifNotEmpty: [ :containers | (self qualifiedNameOfNamespace: containers anyOne) , '\' , anEntity name ]
]

{ #category : 'private - indexes' }
FamixPHPResolver >> qualifiedNameOfNamespace: aNamespace [
	"Its mooseName is App.Model, its PHP name App\Model"

	^ aNamespace mooseName copyReplaceAll: '.' with: '\'
]

{ #category : 'api' }
FamixPHPResolver >> resolve: unresolvedReferences [

	self buildIndexes.
	(self inResolutionOrder: unresolvedReferences) do: [ :reference |
		errorHandler handleErrorsFor: reference context mooseName running: [ self resolveReference: reference ] ]
]

{ #category : 'private - resolution' }
FamixPHPResolver >> resolveByMemberName: aReference [
	"The type of the receiver is unknown: every method, or attribute, of that name is a candidate"

	((aReference kinds includes: FamixPHPMethod)
		 ifTrue: [ methodsByName at: aReference memberName asLowercase ifAbsent: [ #(  ) ] ]
		 ifFalse: [ attributesByName at: aReference memberName ifAbsent: [ #(  ) ] ]) do: [ :candidate |
		aReference association addCandidate: candidate ]
]

{ #category : 'private - resolution' }
FamixPHPResolver >> resolveReference: aReference [

	aReference memberName ifNil: [
		^ aReference resolveTo: (self entityNamed: aReference names kinds: aReference kinds context: aReference context) ].
	aReference names ifEmpty: [ ^ self resolveByMemberName: aReference ].
	aReference resolveTo: (self
			 member: aReference memberName
			 kinds: aReference kinds
			 in: (self entityNamed: aReference names kinds: self typeKinds context: aReference context))
]

{ #category : 'private - stubs' }
FamixPHPResolver >> stubMember: aName kind: aFamixClass in: aType [

	^ (self newStub: aFamixClass named: aName) parentType: aType
]

{ #category : 'private - stubs' }
FamixPHPResolver >> stubNamed: aQualifiedName kind: aFamixClass [
	"A stub in the global namespace (nil) for a name without namespace"

	| segments stub |
	segments := $\ split: aQualifiedName.
	stub := self newStub: aFamixClass named: segments last.
	stub declaredIn: (segments size > 1 ifTrue: [ self namespaceNamed: ($\ join: segments allButLast) ]).
	self declare: stub.
	^ stub
]

{ #category : 'accessing' }
FamixPHPResolver >> typeKinds [

	^ {
		  FamixPHPClass.
		  FamixPHPInterface.
		  FamixPHPTrait.
		  FamixPHPEnum }
]

{ #category : 'private - resolution' }
FamixPHPResolver >> typeOf: anEntity [
	"anEntity is a type, a method of a type, or a closure in one of these"

	anEntity isType ifTrue: [ ^ anEntity ].
	(anEntity isFunction and: [ anEntity isClosure ]) ifTrue: [ ^ self typeOf: anEntity functionOwner ].
	^ anEntity parentType
]
