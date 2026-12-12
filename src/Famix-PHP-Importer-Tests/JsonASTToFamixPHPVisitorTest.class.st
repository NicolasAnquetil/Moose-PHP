"
I test JsonASTToFamixPHPVisitor: each test imports a small PHP source through FamixPHPImporter (the real PHP parser: needs `php` and nikic/php-parser) and checks the Famix entities created.

Main API for tests: `#import:` imports one PHP source (without its `<?php` line) into `model`; `#entityNamed:ofType:` finds one entity in it.
"
Class {
	#name : 'JsonASTToFamixPHPVisitorTest',
	#superclass : 'FamixPHPAbstractImportTest',
	#category : 'Famix-PHP-Importer-Tests',
	#package : 'Famix-PHP-Importer-Tests'
}

{ #category : 'helpers' }
JsonASTToFamixPHPVisitorTest >> referenceOf: anAssociationClass [

	| references |
	references := self referencesOf: anAssociationClass.
	self assert: references size equals: 1.
	^ references first
]

{ #category : 'helpers' }
JsonASTToFamixPHPVisitorTest >> referencesOf: anAssociationClass [

	^ importer unresolvedReferences select: [ :reference | reference association class = anAssociationClass ]
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testArrowFunctionCapturesEnclosingScope [

	| method arrowFunction |
	self import: 'class A { public $k; function m($y) { return array_map(fn($x) => $x + $y + $this->k, []); } }'.
	method := self entityNamed: 'm' ofType: FamixPHPMethod.
	arrowFunction := self entityNamed: '{closure}' ofType: FamixPHPFunction.
	self assert: arrowFunction functionOwner equals: method.
	self assertEmpty: arrowFunction localVariables.
	self assertEmpty: arrowFunction implicitVariables.
	self
		assertCollection: (arrowFunction accesses collect: [ :access | access variable ])
		hasSameElements:
		arrowFunction parameters , method parameters , method implicitVariables , { (self entityNamed: 'k' ofType: FamixPHPAttribute) }
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testArrowFunctionOutsideBehaviours [

	| arrowFunction |
	self import: 'namespace App; $f = fn($x) => $x + $y;'.
	arrowFunction := self entityNamed: '{closure}' ofType: FamixPHPFunction.
	self assert: arrowFunction functionOwner equals: (self entityNamed: 'App' ofType: FamixPHPNamespace).
	self
		assertCollection: (arrowFunction accesses collect: [ :access | access variable ])
		hasSameElements: arrowFunction parameters , { (self entityNamed: 'y' ofType: FamixPHPGlobalVariable) }
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testAttributes [

	| class count kind |
	self import: 'class User {
  const KIND = 1;
  private static $count = 0;
  protected $name, $age;
}'.
	class := self entityNamed: 'User' ofType: FamixPHPClass.
	self
		assertCollection: (class attributes collect: [ :attribute | attribute name ])
		hasSameElements: #( 'KIND' 'count' 'name' 'age' ).
	count := self entityNamed: 'count' ofType: FamixPHPAttribute.
	self assert: count isClassSide.
	self assert: count visibility equals: #private.
	self deny: count isConstant.
	kind := self entityNamed: 'KIND' ofType: FamixPHPAttribute.
	self assert: kind isConstant.
	self assert: kind isClassSide.
	self assert: (self entityNamed: 'age' ofType: FamixPHPAttribute) visibility equals: #protected
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testClass [

	| class |
	self import: 'abstract class User {}
final class Admin {}'.
	class := self entityNamed: 'User' ofType: FamixPHPClass.
	self assert: class isAbstract.
	self deny: class isFinal.
	self assert: (self entityNamed: 'Admin' ofType: FamixPHPClass) isFinal.
	self assert: class parentPackage equals: nil
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testClosure [

	| helper closure |
	self import: 'function helper($y) { $f = function ($x) use ($y) { $z = $x + $y; strlen($z); }; }'.
	helper := self entityNamed: 'helper' ofType: FamixPHPFunction.
	closure := self entityNamed: '{closure}' ofType: FamixPHPFunction.
	self assert: closure functionOwner equals: helper.
	self assert: closure signature equals: '{closure}($x)'.
	self assertCollection: (closure localVariables collect: [ :variable | variable name ]) hasSameElements: #( 'y' 'z' ).
	self assertCollection: (helper localVariables collect: [ :variable | variable name ]) hasSameElements: #( 'f' ).
	self assert: (helper accesses anySatisfy: [ :access | access variable = helper parameters anyOne and: [ access isWrite not ] ]).
	self assert: (self referenceOf: FamixPHPInvocation) association sender equals: closure
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testConstantAccess [

	| access |
	self import: 'namespace App; function f() { return BAR ?? null; }'.
	access := self referenceOf: FamixPHPAccess.
	self assert: access names equals: #( 'App\BAR' 'BAR' ).
	self assert: access kinds equals: { FamixPHPGlobalVariable }
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testConstructorPromotion [

	self import: 'class User { public function __construct(private string $email, $name) {} }'.
	self
		assertCollection: ((self entityNamed: 'User' ofType: FamixPHPClass) attributes collect: [ :attribute | attribute name ])
		hasSameElements: #( 'email' ).
	self assert: (self entityNamed: '__construct' ofType: FamixPHPMethod) parameters size equals: 2
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testFunctionAndGlobalConstant [

	| namespace |
	self import: 'namespace App; const VERSION = 2; function helper($x) {}'.
	namespace := self entityNamed: 'App' ofType: FamixPHPNamespace.
	self assert: (self entityNamed: 'helper' ofType: FamixPHPFunction) functionOwner equals: namespace.
	self assert: (self entityNamed: 'VERSION' ofType: FamixPHPGlobalVariable) isConstant.
	self assert: (self entityNamed: 'VERSION' ofType: FamixPHPGlobalVariable) parentScope equals: namespace
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testFunctionCall [

	| call |
	self import: 'namespace App; function f() { strlen("a"); \Lib\g(); }'.
	call := (self referencesOf: FamixPHPInvocation) first.
	self assert: call names equals: #( 'App\strlen' 'strlen' ).
	self assert: call kinds equals: { FamixPHPFunction }.
	self assert: call association sender equals: (self entityNamed: 'f' ofType: FamixPHPFunction).
	self assert: (self referencesOf: FamixPHPInvocation) last names equals: #( 'Lib\g' )
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testInheritanceAndImplementations [

	| class inheritance |
	self import: 'namespace App; use Lib\Base; class User extends Base implements \Countable, HasName {}'.
	class := self entityNamed: 'User' ofType: FamixPHPClass.
	inheritance := self referenceOf: FamixPHPInheritance.
	self assert: inheritance names equals: #( 'Lib\Base' ).
	self assert: inheritance kinds equals: { FamixPHPClass }.
	self assert: inheritance association subclass equals: class.
	self assert: inheritance context equals: class.
	self
		assertCollection: ((self referencesOf: FamixPHPImplementation) collect: [ :reference | reference names first ])
		hasSameElements: #( 'Countable' 'App\HasName' ).
	(self referencesOf: FamixPHPImplementation) do: [ :reference |
		self assert: reference association implementingClass equals: class ]
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testInterfaceExtendsInterfaces [

	self import: 'interface A extends B, C {}'.
	self assert: (self referencesOf: FamixPHPInheritance) size equals: 2.
	(self referencesOf: FamixPHPInheritance) do: [ :reference | self assert: reference kinds equals: { FamixPHPInterface } ]
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testInterfaceTraitEnum [

	| enum |
	self import: 'interface HasName {}
trait Named {}
enum Suit { case Hearts; case Spades; }'.
	self assert: (self entityNamed: 'HasName' ofType: FamixPHPInterface) isInterface.
	self assert: (model allWithType: FamixPHPTrait) anyOne name equals: 'Named'.
	enum := self entityNamed: 'Suit' ofType: FamixPHPEnum.
	self assertCollection: (enum enumValues collect: [ :value | value name ]) hasSameElements: #( 'Hearts' 'Spades' )
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testMemberAccesses [

	| accesses |
	self import: 'class User { public $p; static $r; function m($o) { $this->p = 1; $o->q; static::$r; Base::C; } }'.
	accesses := self referencesOf: FamixPHPAccess.
	self assertCollection: (accesses collect: [ :reference | reference names -> reference memberName ]) hasSameElements: {
			(#( 'self' ) -> 'p').
			(#(  ) -> 'q').
			(#( 'static' ) -> 'r').
			(#( 'Base' ) -> 'C') }.
	self assert: (accesses detect: [ :reference | reference memberName = 'p' ]) association isWrite.
	self deny: (accesses detect: [ :reference | reference memberName = 'q' ]) association isWrite
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testMethodCalls [

	| calls |
	self import:
		'class User extends Base { function m($x) { $x->run(); $this->label(); self::s(); parent::__construct(); Lib::t(); } }'.
	calls := self referencesOf: FamixPHPInvocation.
	self assertCollection: (calls collect: [ :reference | reference names -> reference memberName ]) hasSameElements: {
			(#(  ) -> 'run').
			(#( 'self' ) -> 'label').
			(#( 'self' ) -> 's').
			(#( 'parent' ) -> '__construct').
			(#( 'Lib' ) -> 't') }.
	calls do: [ :reference | self assert: (reference kinds = { FamixPHPMethod } and: [ reference context name = 'm' ]) ]
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testMethods [

	| class constructor count |
	self import: 'abstract class User {
  public function __construct($name, $age) {}
  abstract protected function label();
  private static function count() {}
}'.
	class := self entityNamed: 'User' ofType: FamixPHPClass.
	self assert: class methods size equals: 3.
	constructor := self entityNamed: '__construct' ofType: FamixPHPMethod.
	self assert: constructor kind equals: #constructor.
	self assert: constructor signature equals: '__construct($name, $age)'.
	self assert: constructor visibility equals: #public.
	self assert: (self entityNamed: 'label' ofType: FamixPHPMethod) isAbstract.
	self assert: (self entityNamed: 'label' ofType: FamixPHPMethod) visibility equals: #protected.
	count := self entityNamed: 'count' ofType: FamixPHPMethod.
	self assert: count isClassSide.
	self assert: count visibility equals: #private.
	self assert: count parentType equals: class
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testNamespaceSharedByFiles [

	workFolder / 'project' / 'other.php' writeStreamDo: [ :stream | stream << '<?php namespace App; class Other {}' ].
	self import: 'namespace App; class User {}'.
	self assert: (model allWithType: FamixPHPNamespace) size equals: 1.
	self assert: (self entityNamed: 'App' ofType: FamixPHPNamespace) childEntities size equals: 2
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testNamespaces [

	| namespace |
	self import: 'namespace App\Model; class User {}'.
	namespace := self entityNamed: 'Model' ofType: FamixPHPNamespace.
	self assert: namespace parentPackage equals: (self entityNamed: 'App' ofType: FamixPHPNamespace).
	self assert: (self entityNamed: 'User' ofType: FamixPHPClass) parentPackage equals: namespace.
	self assert: (self entityNamed: 'User' ofType: FamixPHPClass) typeContainer equals: namespace.
	self assertCollection: namespace types hasSameElements: { (self entityNamed: 'User' ofType: FamixPHPClass) }
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testNewInstanceofAndCatchAreReferences [

	| method |
	self import: 'function f($b) { new A(); if ($b instanceof B) {} try {} catch (C $e) {} return D::class; }'.
	method := self entityNamed: 'f' ofType: FamixPHPFunction.
	self
		assertCollection: ((self referencesOf: FamixPHPReference) collect: [ :reference | reference names first ])
		hasSameElements: #( 'A' 'B' 'C' 'D' ).
	(self referencesOf: FamixPHPReference) do: [ :reference | self assert: reference association referencer equals: method ]
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testQualifiedMooseNames [

	self import: 'namespace App\Model;
class User { public $name; function label($x) {} }
interface HasName {}
trait Named {}
enum Suit {}
function helper() {}'.
	self assert: (self entityNamed: 'Model' ofType: FamixPHPNamespace) mooseName equals: 'App.Model'.
	self assert: (self entityNamed: 'User' ofType: FamixPHPClass) mooseName equals: 'App.Model.User'.
	self assert: (self entityNamed: 'HasName' ofType: FamixPHPInterface) mooseName equals: 'App.Model.HasName'.
	self assert: (self entityNamed: 'Named' ofType: FamixPHPTrait) mooseName equals: 'App.Model.Named'.
	self assert: (self entityNamed: 'Suit' ofType: FamixPHPEnum) mooseName equals: 'App.Model.Suit'.
	self assert: (self entityNamed: 'label' ofType: FamixPHPMethod) mooseName equals: 'App.Model.User.label($x)'.
	self assert: (self entityNamed: 'name' ofType: FamixPHPAttribute) mooseName equals: 'App.Model.User.name'.
	self assert: (self entityNamed: 'helper' ofType: FamixPHPFunction) mooseName equals: 'App.Model.helper()'
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testResolveToSetsTheTarget [

	| inheritance base |
	self import: 'class Base {} class User extends Base {}'.
	inheritance := self referenceOf: FamixPHPInheritance.
	base := self entityNamed: 'Base' ofType: FamixPHPClass.
	inheritance resolveTo: base.
	self assert: (self entityNamed: 'User' ofType: FamixPHPClass) superclass equals: base
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testSameNameInTwoNamespaces [

	workFolder / 'project' / 'other.php' writeStreamDo: [ :stream | stream << '<?php namespace Admin; class User {}' ].
	self import: 'namespace App; class User {}'.
	self
		assertCollection: ((model allWithType: FamixPHPClass) collect: [ :class | class mooseName ])
		hasSameElements: #( 'App.User' 'Admin.User' )
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testSourceAnchorsAndComments [

	| class |
	self import: '/** A user */
class User {}'.
	class := self entityNamed: 'User' ofType: FamixPHPClass.
	self assert: class sourceAnchor fileName equals: 'test.php'.
	self assert: class sourceText equals: 'class User {}'.
	self assert: class comments size equals: 1.
	self assert: class comments anyOne sourceAnchor sourceText equals: '/** A user */'
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testThisIsAnImplicitVariable [

	| method |
	self import: 'class User { public $name, $first; function name() { return $this->name . $this->first; } }'.
	method := self entityNamed: 'name' ofType: FamixPHPMethod.
	self assert: method implicitVariables size equals: 1.
	self assertEmpty: method localVariables
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testTopLevelCodeHasNoReferences [

	self import: '$x = new A(); f();'.
	self assertEmpty: importer unresolvedReferences.
	self assertEmpty: (model allWithType: FamixPHPAccess)
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testTraitUsage [

	| usage |
	self import: 'class User { use Named; }'.
	usage := self referenceOf: FamixPHPTraitUsage.
	self assert: usage names equals: #( 'Named' ).
	self assert: usage association user equals: (self entityNamed: 'User' ofType: FamixPHPClass)
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testTypeHints [

	| typings |
	self import: 'class User { private ?Base $p; function m(int $a, Base $b): ?string {} }'.
	typings := self referencesOf: FamixPHPEntityTyping.
	self assertCollection: (typings collect: [ :reference | reference association typedEntity name ]) hasSameElements: #( 'p' 'b' ).
	typings do: [ :reference | self assert: reference names equals: #( 'Base' ) ].
	self assert: (self entityNamed: 'a' ofType: FamixPHPParameter) declaredType name equals: 'int'.
	self assert: (self entityNamed: 'm' ofType: FamixPHPMethod) declaredType name equals: 'string'.
	self assert: (model allWithType: FamixPHPPrimitiveType) size equals: 2
]

{ #category : 'tests - references' }
JsonASTToFamixPHPVisitorTest >> testVariableAccesses [

	| accesses |
	self import: 'function f($a) { $b = $a; $c[$a] = 1; $b .= "x"; }'.
	accesses := (model allWithType: FamixPHPAccess) collect: [ :access | access variable name -> access isWrite ].
	self assertCollection: accesses hasSameElements: {
			('b' -> true).
			('a' -> false).
			('c' -> true).
			('a' -> false).
			('b' -> true) }.
	self assertEmpty: importer unresolvedReferences
]

{ #category : 'tests' }
JsonASTToFamixPHPVisitorTest >> testVariables [

	| helper |
	self import: 'function helper($x) {
  $total = 0;
  foreach ($x as $item) { $total = $total + $item; }
  global $config;
  $config = $total;
}
$top = 1;'.
	helper := self entityNamed: 'helper' ofType: FamixPHPFunction.
	self assertCollection: (helper parameters collect: [ :parameter | parameter name ]) hasSameElements: #( 'x' ).
	self assertCollection: (helper localVariables collect: [ :variable | variable name ]) hasSameElements: #( 'total' 'item' ).
	self
		assertCollection: ((model allWithType: FamixPHPGlobalVariable) collect: [ :variable | variable name ])
		hasSameElements: #( 'config' 'top' )
]
