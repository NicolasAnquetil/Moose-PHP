"
I test FamixPHPResolver through a whole import: names across files and namespaces, case rules, the namespace fallback of functions and constants, self/parent/static, members inherited from superclasses, traits and interfaces, stubs, candidates by name, and errors for missing members.
"
Class {
	#name : 'FamixPHPResolverTest',
	#superclass : 'FamixPHPAbstractImportTest',
	#category : 'Famix-PHP-Importer-Tests',
	#package : 'Famix-PHP-Importer-Tests'
}

{ #category : 'helpers' }
FamixPHPResolverTest >> invocationOf: aMethodName [

	| invocations |
	invocations := self invocationsOf: aMethodName.
	self assert: invocations size equals: 1.
	^ invocations anyOne
]

{ #category : 'helpers' }
FamixPHPResolverTest >> invocationsOf: aMethodName [

	^ (model allWithType: FamixPHPInvocation) select: [ :invocation | invocation signature = aMethodName ]
]

{ #category : 'tests' }
FamixPHPResolverTest >> testClassNamesAreCaseInsensitive [

	self import: 'class User {} function f() { return new user(); }'.
	self
		assert: (model allWithType: FamixPHPReference) anyOne referredEntity
		equals: (self entityNamed: 'User' ofType: FamixPHPClass).
	self assert: (model allWithType: FamixPHPClass) size equals: 1
]

{ #category : 'tests' }
FamixPHPResolverTest >> testConstantFromInterface [

	| access |
	self import: 'interface HasKind { const KIND = 1; }
class User implements HasKind { function m() { return self::KIND; } }'.
	access := (model allWithType: FamixPHPAccess) anyOne.
	self assert: access variable parentType equals: (self entityNamed: 'HasKind' ofType: FamixPHPInterface)
]

{ #category : 'tests' }
FamixPHPResolverTest >> testConstantNamesAreCaseSensitive [

	| accesses |
	self import: 'namespace App; const BAR = 1; function f() { return BAR + Bar; }'.
	accesses := (model allWithType: FamixPHPAccess) collect: [ :access | access variable ].
	self assertCollection: accesses hasSameElements: {
			(self entityNamed: 'BAR' ofType: FamixPHPGlobalVariable).
			(self entityNamed: 'Bar' ofType: FamixPHPGlobalVariable) }.
	self assert: (self entityNamed: 'Bar' ofType: FamixPHPGlobalVariable) isStub
]

{ #category : 'tests' }
FamixPHPResolverTest >> testEnumValue [

	self import: 'enum Suit { case Hearts; } function f() { return Suit::Hearts; }'.
	self assert: (model allWithType: FamixPHPAccess) anyOne variable equals: (self entityNamed: 'Hearts' ofType: FamixPHPEnumValue)
]

{ #category : 'tests' }
FamixPHPResolverTest >> testFunctionFallsBackToGlobalNamespace [

	| strlen |
	self import: 'namespace App; function local() {} function f() { local(); strlen("a"); }'.
	self assert: (self invocationOf: 'local') candidates anyOne equals: (self entityNamed: 'local' ofType: FamixPHPFunction).
	strlen := (self invocationOf: 'strlen') candidates anyOne.
	self assert: strlen isStub.
	self assert: strlen mooseName equals: 'strlen'
]

{ #category : 'tests' }
FamixPHPResolverTest >> testMemberFromTrait [

	self import: 'trait Named { public $name; function label() {} }
class User { use Named; function m() { $this->label(); return $this->name; } }'.
	self assert: (self invocationOf: 'label') candidates anyOne parentType equals: (self entityNamed: 'Named' ofType: FamixPHPTrait).
	self
		assert: ((model allWithType: FamixPHPAccess) detect: [ :access | access variable name = 'name' ]) variable parentType
		equals: (self entityNamed: 'Named' ofType: FamixPHPTrait)
]

{ #category : 'tests' }
FamixPHPResolverTest >> testMemberOfStubAncestorIsAStub [

	| run |
	self import: 'class User extends \Vendor\Base { function m() { $this->run(); } }'.
	run := (self invocationOf: 'run') candidates anyOne.
	self assert: run isStub.
	self assert: run parentType equals: (self entityNamed: 'User' ofType: FamixPHPClass) superclass
]

{ #category : 'tests' }
FamixPHPResolverTest >> testMethodNamesAreCaseInsensitive [

	self import: 'class User { function Label() {} function m() { $this->label(); } }'.
	self assert: (self invocationOf: 'label') candidates anyOne name equals: 'Label'
]

{ #category : 'tests' }
FamixPHPResolverTest >> testMissingMemberIsAnError [

	self importAllowingErrors: 'class User { function m() { $this->nope(); } }'.
	self assert: importer errors size equals: 1.
	self assert: (importer errors first key endsWith: 'User.m()').
	self assertEmpty: (self invocationOf: 'nope') candidates
]

{ #category : 'tests' }
FamixPHPResolverTest >> testSelfInClosureIsTheEnclosingClass [

	| user |
	self import: 'class User { function m() { $f = function () { $this->helper(); self::helper(); }; } function helper() {} }'.
	user := self entityNamed: 'User' ofType: FamixPHPClass.
	(self invocationsOf: 'helper') do: [ :invocation | self assert: invocation candidates anyOne parentType equals: user ]
]

{ #category : 'tests' }
FamixPHPResolverTest >> testSelfParentStatic [

	| base user |
	self import: 'class Base { function __construct() {} static function make() {} }
class User extends Base {
  function __construct() { parent::__construct(); self::make(); static::helper(); $this->helper(); }
  function helper() {}
}'.
	base := self entityNamed: 'Base' ofType: FamixPHPClass.
	user := self entityNamed: 'User' ofType: FamixPHPClass.
	self assert: (self invocationOf: '__construct') candidates anyOne parentType equals: base.
	self assert: (self invocationOf: 'make') candidates anyOne parentType equals: base.
	(self invocationsOf: 'helper') do: [ :invocation | self assert: invocation candidates anyOne parentType equals: user ]
]

{ #category : 'tests' }
FamixPHPResolverTest >> testStubForUnknownType [

	| base |
	self import: 'class A extends \Vendor\Lib\Base {} class B extends \Vendor\Lib\Base {}'.
	base := (self entityNamed: 'A' ofType: FamixPHPClass) superclass.
	self assert: base isStub.
	self assert: base mooseName equals: 'Vendor.Lib.Base'.
	self assert: base parentPackage isStub.
	self assert: (self entityNamed: 'B' ofType: FamixPHPClass) superclass equals: base
]

{ #category : 'tests' }
FamixPHPResolverTest >> testTypesAcrossFilesAndNamespaces [

	| user |
	self addFile: 'Base.php' source: 'namespace Lib; class Base {} interface HasName {}'.
	self import: 'namespace App; use Lib\Base; class User extends Base implements \Lib\HasName { function m(Base $b) {} }'.
	user := self entityNamed: 'User' ofType: FamixPHPClass.
	self assert: user superclass equals: (self entityNamed: 'Base' ofType: FamixPHPClass).
	self deny: user superclass isStub.
	self assert: user interfaceImplementations anyOne interface equals: (self entityNamed: 'HasName' ofType: FamixPHPInterface).
	self assert: (self entityNamed: 'b' ofType: FamixPHPParameter) declaredType equals: user superclass
]

{ #category : 'tests' }
FamixPHPResolverTest >> testUnknownReceiverHasCandidatesByName [

	self import: 'class A { function run() {} } class B { function run() {} } function f($x) { $x->run(); }'.
	self
		assertCollection: (self invocationOf: 'run') candidates
		hasSameElements: ((model allWithType: FamixPHPMethod) select: [ :method | method name = 'run' ])
]
