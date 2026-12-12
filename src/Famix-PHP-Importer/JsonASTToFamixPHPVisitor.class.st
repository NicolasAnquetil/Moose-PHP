"
I turn the JSON AST of PHP files (nikic/php-parser, names resolved) into a FamixPHPModel.

Declarations: namespaces, classes, interfaces, traits, enums and their values, functions, methods, closures and arrow functions (functions named {closure}, owned by the enclosing behaviour, or by the namespace outside any), attributes (properties, class constants, promoted constructor parameters), global constants, parameters, local, implicit (`$this`) and global variables, comments, source anchors.

References: I create their Famix association with its source and anchor, and record a FamixPHPUnresolvedReference for symbol resolution to find its target (`#unresolvedReferences`):
- extends (Inheritance), implements (Implementation), trait use (TraitUsage), type hints of properties, parameters and return values (EntityTyping);
- in behaviours: function, method and static calls (Invocation), property, static property, class constant and constant fetches (Access), new, instanceof, catch, X::class (Reference).
Variable accesses and built-in types (int, string…) are resolved directly: an Access to the variable, an EntityTyping to a FamixPHPPrimitiveType.

A node is a Dictionary with a `nodeType` ('Stmt_Class'…): `#visit:` sends `visit<nodeType without _>:` (`#visitStmtClass:`) when I understand it, otherwise visits the node's children.

Collaborators: FamixPHPImporter creates me on its model and sends me `#visitFile:ast:` for each file, in the error context of that file. FamixPHPModel and its entities, FamixPHPUnresolvedReference.

Invariants:
- `currentNamespace`, `currentType`, `currentBehaviour`: the entities enclosing the node being visited, nil outside any; all nil at the top of a file.
- `writing` is true while visiting the left side of an assignment (and the variable of a catch): accesses there are writes.
- one FamixPHPNamespace per namespace name, shared by all files; 'A\B' is the namespace B inside the namespace A.
- one global variable per name, in no namespace (PHP global variables are not namespaced); one FamixPHPPrimitiveType per built-in type name.
- a variable is created at its first occurrence in its behaviour, unless it is a parameter or declared `global`.
- `use ($y)` of a closure: the enclosing behaviour reads its $y, the closure has its own local $y (captured by value or by reference alike).
- `arrowFunctions`: each arrow function visited, with its enclosing behaviour (nil outside any). An arrow function captures the enclosing scope: a variable that is not one of its parameters is the variable of its enclosing behaviour.
- source anchors are FamixPHPIndexedFileAnchor: the file relative to the model's root folder, 1-based positions.

Not handled yet: anonymous classes, `define()`, `$$x`, dynamic names (`new $c`, `$f()`, `$o->$m()`), union and intersection types, trait adaptations, references in top-level code (outside functions and methods).

Main API:
```st
visitor := JsonASTToFamixPHPVisitor on: aFamixPHPModel.
visitor visitFile: aFileReference ast: anArrayOfStatements.
visitor unresolvedReferences.
```
"
Class {
	#name : 'JsonASTToFamixPHPVisitor',
	#superclass : 'Object',
	#instVars : [
		'model',
		'fileName',
		'namespaces',
		'globals',
		'declaredGlobals',
		'currentNamespace',
		'currentBehaviour',
		'unresolvedReferences',
		'primitiveTypes',
		'writing',
		'currentType',
		'arrowFunctions'
	],
	#category : 'Famix-PHP-Importer-Visitor',
	#package : 'Famix-PHP-Importer',
	#tag : 'Visitor'
}

{ #category : 'flags' }
JsonASTToFamixPHPVisitor class >> modifierAbstract [

	^ 16
]

{ #category : 'flags' }
JsonASTToFamixPHPVisitor class >> modifierFinal [

	^ 32
]

{ #category : 'flags' }
JsonASTToFamixPHPVisitor class >> modifierPrivate [

	^ 4
]

{ #category : 'flags' }
JsonASTToFamixPHPVisitor class >> modifierProtected [

	^ 2
]

{ #category : 'flags' }
JsonASTToFamixPHPVisitor class >> modifierPublic [
	"nikic/php-parser Modifiers::PUBLIC"

	^ 1
]

{ #category : 'flags' }
JsonASTToFamixPHPVisitor class >> modifierStatic [

	^ 8
]

{ #category : 'instance creation' }
JsonASTToFamixPHPVisitor class >> on: aFamixPHPModel [

	^ self new model: aFamixPHPModel
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> anchor: anEntity from: aNode [
	"Answers anEntity"

	^ self
		  anchor: anEntity
		  startPos: ((aNode at: 'attributes') at: 'startFilePos')
		  endPos: ((aNode at: 'attributes') at: 'endFilePos')
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> anchor: anEntity startPos: startFilePos endPos: endFilePos [
	"Answers anEntity. File positions of the parser start at 0, those of Famix at 1"

	anEntity sourceAnchor: (model newIndexedFileAnchor
			 fileName: fileName;
			 startPos: startFilePos + 1;
			 endPos: endFilePos + 1;
			 yourself).
	^ anEntity
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> captures: aName in: aBehaviour [
	"An arrow function captures the enclosing scope: its variables other than its parameters"

	^ (arrowFunctions includesKey: aBehaviour) and: [ aBehaviour parameters noneSatisfy: [ :parameter | parameter name = aName ] ]
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> classKinds [

	^ {
		  FamixPHPClass.
		  FamixPHPInterface.
		  FamixPHPEnum.
		  FamixPHPTrait }
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> closureFrom: aNode [
	"A closure or arrow function: a function named {closure}, owned by the enclosing behaviour, or by the namespace outside any"

	^ (self anchor: (model newFunctionNamed: '{closure}') from: aNode)
		  functionOwner: (currentBehaviour ifNil: [ currentNamespace ]);
		  yourself
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> commentsOf: aNode to: anEntity [

	((aNode at: 'attributes') at: 'comments' ifAbsent: [ #(  ) ]) do: [ :comment |
		self anchor: (model newComment commentedEntity: anEntity) startPos: (comment at: 'filePos') endPos: (comment at: 'endFilePos') ]
]

{ #category : 'private - context' }
JsonASTToFamixPHPVisitor >> currentBehaviour [
	"The function or method being visited, nil outside any"

	^ currentBehaviour
]

{ #category : 'private - context' }
JsonASTToFamixPHPVisitor >> currentNamespace [
	"The namespace being visited, nil outside any"

	^ currentNamespace
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> declare: anEntity from: aNode [
	"Names anEntity after aNode, gives it its anchor and comments"

	anEntity name: ((aNode at: 'name') at: 'name').
	self anchor: anEntity from: aNode.
	self commentsOf: aNode to: anEntity.
	^ anEntity
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> globalNamed: aName [

	^ globals at: aName ifAbsentPut: [ model newGlobalVariableNamed: aName ]
]

{ #category : 'initialization' }
JsonASTToFamixPHPVisitor >> initialize [

	super initialize.
	namespaces := Dictionary new.
	globals := Dictionary new.
	declaredGlobals := Dictionary new.
	unresolvedReferences := OrderedCollection new.
	primitiveTypes := Dictionary new.
	arrowFunctions := IdentityDictionary new.
	writing := false
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> isName: aNode [
	"A Name, Name_FullyQualified or Name_Relative node; otherwise an expression (new $class, $f())"

	^ aNode isDictionary and: [ (aNode at: 'nodeType') beginsWith: 'Name' ]
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> member: aNode in: typeNames invocation: isInvocation [
	"An invocation of the method, or an access to the attribute, named by aNode in the type typeNames (empty when unknown). A member named by an expression ($o->$name) is visited, not handled as a member yet"

	| name memberName |
	currentBehaviour ifNil: [ ^ self ].
	name := aNode at: 'name'.
	(#( 'Identifier' 'VarLikeIdentifier' ) includes: (name at: 'nodeType')) ifFalse: [ ^ self reading: [ self visit: name ] ].
	memberName := name at: 'name'.
	isInvocation
		ifTrue: [
				(self unresolved: ((model newInvocation sender: currentBehaviour) signature: memberName) from: aNode)
					names: typeNames;
					memberName: memberName;
					kinds: { FamixPHPMethod };
					setter: #addCandidate: ]
		ifFalse: [
				(self
					 unresolved: (model newAccess
							  accessor: currentBehaviour;
							  isWrite: writing;
							  yourself)
					 from: aNode)
					names: typeNames;
					memberName: memberName;
					kinds: {
							FamixPHPAttribute.
							FamixPHPEnumValue };
					setter: #variable: ]
]

{ #category : 'accessing' }
JsonASTToFamixPHPVisitor >> model [

	^ model
]

{ #category : 'accessing' }
JsonASTToFamixPHPVisitor >> model: aFamixPHPModel [

	model := aFamixPHPModel
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> namesOf: aNameNode [
	"The names to look up for aNameNode, in order: an unqualified function or constant name is looked up in the current namespace (namespacedName), then in the global one"

	^ ((aNameNode at: 'attributes') at: 'namespacedName' ifAbsent: [ nil ])
		  ifNil: [ { (aNameNode at: 'name') } ]
		  ifNotNil: [ :namespaced |
				  {
					  (namespaced at: 'name').
					  (aNameNode at: 'name') } ]
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> namespaceNamed: aQualifiedName [
	"'A\B' is the namespace B in the namespace A"

	^ namespaces at: aQualifiedName ifAbsentPut: [
			  | segments namespace |
			  segments := $\ split: aQualifiedName.
			  namespace := model newNamespaceNamed: segments last.
			  segments size > 1 ifTrue: [ namespace parentPackage: (self namespaceNamed: ($\ join: segments allButLast)) ].
			  namespace ]
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> primitiveTypeNamed: aName [
	"Built-in type names are case-insensitive"

	^ primitiveTypes at: aName asLowercase ifAbsentPut: [ model newPrimitiveTypeNamed: aName asLowercase ]
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> reading: aBlock [
	"Visits in aBlock are reads, even on the left side of an assignment"

	| previous |
	previous := writing.
	writing := false.
	aBlock ensure: [ writing := previous ]
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> receiverNamesOf: anExpression [
	"The type of the receiver of a member: the current class for $this, unknown otherwise"

	^ ((anExpression at: 'nodeType') = 'Expr_Variable' and: [ (anExpression at: 'name') = 'this' ])
		  ifTrue: [ #( 'self' ) ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> referTo: aNameNode kinds: famixClasses [
	"A reference from the current behaviour to the type aNameNode"

	(self unresolved: (model newReference referencer: currentBehaviour) from: aNameNode)
		names: (self namesOf: aNameNode);
		kinds: famixClasses;
		setter: #referredEntity:
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> staticMember: aNode invocation: isInvocation [
	"X::m(), X::$p, X::C. A class given by an expression ($o::m()) is visited, its type unknown"

	| class |
	class := aNode at: 'class'.
	(self isName: class)
		ifTrue: [ self member: aNode in: (self namesOf: class) invocation: isInvocation ]
		ifFalse: [
				self reading: [ self visit: class ].
				self member: aNode in: #(  ) invocation: isInvocation ]
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> superTypesOf: aType from: aNode [
	"extends: a class name or null (class), interface names (interface), absent (trait, enum); implements: interface names (class, enum)"

	| extends |
	extends := (aNode at: 'extends' ifAbsent: [ nil ]) ifNil: [ #(  ) ].
	(extends isDictionary
		 ifTrue: [ { extends } ]
		 ifFalse: [ extends ]) do: [ :superName |
			(self unresolved: (model newInheritance subclass: aType) from: superName)
				names: (self namesOf: superName);
				kinds: { (extends isDictionary
						 ifTrue: [ FamixPHPClass ]
						 ifFalse: [ FamixPHPInterface ]) };
				setter: #superclass: ].
	(aNode at: 'implements' ifAbsent: [ #(  ) ]) do: [ :interfaceName |
			(self unresolved: (model newImplementation implementingClass: aType) from: interfaceName)
				names: (self namesOf: interfaceName);
				kinds: { FamixPHPInterface };
				setter: #interface: ]
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> typeOf: anEntity from: aTypeNode [
	"A type hint: nil (none), a built-in type (Identifier), a class name, a nullable type (?T). Union and intersection types are not handled yet"

	| nodeType |
	aTypeNode ifNil: [ ^ self ].
	nodeType := aTypeNode at: 'nodeType'.
	nodeType = 'NullableType' ifTrue: [ ^ self typeOf: anEntity from: (aTypeNode at: 'type') ].
	nodeType = 'Identifier' ifTrue: [
			^ self
				  anchor: (model newEntityTyping
						   typedEntity: anEntity;
						   declaredType: (self primitiveTypeNamed: (aTypeNode at: 'name'));
						   yourself)
				  from: aTypeNode ].
	(self isName: aTypeNode) ifFalse: [ ^ self ].
	(self unresolved: (model newEntityTyping typedEntity: anEntity) from: aTypeNode)
		names: (self namesOf: aTypeNode);
		kinds: self classKinds;
		setter: #declaredType:
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> unresolved: anAssociation from: aNode [
	"Anchors anAssociation on aNode and records it as an unresolved reference, answered for the caller to set its names, kinds and setter"

	| reference |
	self anchor: anAssociation from: aNode.
	reference := FamixPHPUnresolvedReference new
		             association: anAssociation;
		             memberName: nil;
		             context: (currentBehaviour ifNil: [ currentType ]);
		             yourself.
	unresolvedReferences add: reference.
	^ reference
]

{ #category : 'accessing' }
JsonASTToFamixPHPVisitor >> unresolvedReferences [

	^ unresolvedReferences
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> variableNamed: aName enclosing: anArrowFunction from: aNode [
	"The variable aName of the behaviour enclosing anArrowFunction, a global variable outside any"

	^ (arrowFunctions at: anArrowFunction)
		  ifNil: [ self globalNamed: aName ]
		  ifNotNil: [ :enclosingBehaviour | self variableNamed: aName in: enclosingBehaviour from: aNode ]
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> variableNamed: aName in: aBehaviour from: aNode [
	"The parameter, implicit ($this, in a method or a closure) or local variable aName of aBehaviour, created at its first occurrence, or the global variable if aBehaviour declared it global"

	(self captures: aName in: aBehaviour) ifTrue: [ ^ self variableNamed: aName enclosing: aBehaviour from: aNode ].
	((declaredGlobals at: aBehaviour ifAbsent: [ #(  ) ]) includes: aName) ifTrue: [ ^ self globalNamed: aName ].
	aName = 'this' ifTrue: [
			^ aBehaviour implicitVariables
				  ifEmpty: [ (model newImplicitVariableNamed: aName) parentBehaviouralEntity: aBehaviour ]
				  ifNotEmpty: [ :variables | variables anyOne ] ].
	^ aBehaviour parameters , aBehaviour localVariables
		  detect: [ :variable | variable name = aName ]
		  ifNone: [ (self anchor: (model newLocalVariableNamed: aName) from: aNode) parentBehaviouralEntity: aBehaviour ]
]

{ #category : 'private - entities' }
JsonASTToFamixPHPVisitor >> visibilityFrom: flags [

	(flags anyMask: self class modifierPrivate) ifTrue: [ ^ #private ].
	(flags anyMask: self class modifierProtected) ifTrue: [ ^ #protected ].
	^ #public
]

{ #category : 'visiting' }
JsonASTToFamixPHPVisitor >> visit: aNodeOrCollection [
	"A node is a Dictionary with a nodeType; Arrays hold nodes; anything else is a leaf value"

	aNodeOrCollection isDictionary ifTrue: [ ^ self visitNode: aNodeOrCollection ].
	aNodeOrCollection isArray ifTrue: [ aNodeOrCollection do: [ :each | self visit: each ] ]
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitBehaviour: aBehaviour from: aNode [
	"An abstract method has no statements (stmts is nil); the body of an arrow function is an expression. A closure is visited inside its enclosing behaviour, which is current again after it"

	| enclosingBehaviour |
	enclosingBehaviour := currentBehaviour.
	currentBehaviour := aBehaviour.
	[
		self visit: (aNode at: 'params').
		self typeOf: aBehaviour from: (aNode at: 'returnType').
		self visit: (aNode at: 'stmts' ifAbsent: [ aNode at: 'expr' ]) ] ensure: [ currentBehaviour := enclosingBehaviour ].
	aBehaviour signature: (String streamContents: [ :stream |
				 stream << aBehaviour name << '('.
				 aBehaviour parameters do: [ :parameter | stream << '$' << parameter name ] separatedBy: [ stream << ', ' ].
				 stream << ')' ])
]

{ #category : 'visiting' }
JsonASTToFamixPHPVisitor >> visitChildren: aNode [

	aNode keysAndValuesDo: [ :key :value | key = 'attributes' ifFalse: [ self visit: value ] ]
]

{ #category : 'visiting - variables' }
JsonASTToFamixPHPVisitor >> visitExprArrayDimFetch: aNode [
	"$a[$i] = ...: $a is written, $i is read"

	self visit: (aNode at: 'var').
	self reading: [ self visit: (aNode at: 'dim') ]
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitExprArrowFunction: aNode [
	"fn($x) => ...: the variables other than its parameters are those of the enclosing behaviour (see #variableNamed:in:from:)"

	| arrowFunction |
	arrowFunction := self closureFrom: aNode.
	arrowFunctions at: arrowFunction put: currentBehaviour.
	self visitBehaviour: arrowFunction from: aNode
]

{ #category : 'visiting - variables' }
JsonASTToFamixPHPVisitor >> visitExprAssign: aNode [
	"Also Expr_AssignRef and every Expr_AssignOp_*: the left side is written"

	self writing: [ self visit: (aNode at: 'var') ].
	self visit: (aNode at: 'expr')
]

{ #category : 'visiting - variables' }
JsonASTToFamixPHPVisitor >> visitExprAssignRef: aNode [

	self visitExprAssign: aNode
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprClassConstFetch: aNode [
	"X::C: an access to a class constant or enum value; X::class: a reference to X"

	(currentBehaviour isNotNil and: [ (self isName: (aNode at: 'class')) and: [ ((aNode at: 'name') at: 'name') = 'class' ] ])
		ifTrue: [ ^ self referTo: (aNode at: 'class') kinds: self classKinds ].
	self staticMember: aNode invocation: false
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitExprClosure: aNode [
	"function ($x) use ($y) {...}: the enclosing behaviour reads $y, the closure has its own local $y"

	| closure |
	closure := self closureFrom: aNode.
	(aNode at: 'uses') do: [ :use |
			| variable |
			variable := use at: 'var'.
			self reading: [ self visit: variable ].
			self anchor: ((model newLocalVariableNamed: (variable at: 'name')) parentBehaviouralEntity: closure) from: use ].
	self visitBehaviour: closure from: aNode
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprConstFetch: aNode [
	"C: an access to a global constant. true, false and null are constants too, not handled as such"

	currentBehaviour ifNil: [ ^ self ].
	(#( 'true' 'false' 'null' ) includes: ((aNode at: 'name') at: 'name') asLowercase) ifTrue: [ ^ self ].
	(self
		 unresolved: (model newAccess
				  accessor: currentBehaviour;
				  isWrite: false;
				  yourself)
		 from: aNode)
		names: (self namesOf: (aNode at: 'name'));
		kinds: { FamixPHPGlobalVariable };
		setter: #variable:
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprFuncCall: aNode [
	"f(): an invocation of the function f; $f() is not handled yet"

	| name |
	name := aNode at: 'name'.
	(currentBehaviour isNotNil and: [ self isName: name ])
		ifTrue: [
				(self unresolved: ((model newInvocation sender: currentBehaviour) signature: (name at: 'name')) from: aNode)
					names: (self namesOf: name);
					kinds: { FamixPHPFunction };
					setter: #addCandidate: ]
		ifFalse: [ self visit: name ].
	self reading: [ self visit: (aNode at: 'args') ]
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprInstanceof: aNode [

	(currentBehaviour isNotNil and: [ self isName: (aNode at: 'class') ]) ifTrue: [
		self referTo: (aNode at: 'class') kinds: self classKinds ].
	self visit: (aNode at: 'expr')
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprMethodCall: aNode [
	"$o->m(): an invocation of a method m, of the current class for $this, of an unknown type otherwise. $o->$m() is not handled yet"

	self reading: [ self visit: (aNode at: 'var') ].
	self member: aNode in: (self receiverNamesOf: (aNode at: 'var')) invocation: true.
	self reading: [ self visit: (aNode at: 'args') ]
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprNew: aNode [
	"new X: a reference to the class X. new $class and anonymous classes are not handled yet"

	(currentBehaviour isNotNil and: [ self isName: (aNode at: 'class') ]) ifTrue: [
		self referTo: (aNode at: 'class') kinds: { FamixPHPClass } ].
	self reading: [ self visit: (aNode at: 'args') ]
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprNullsafeMethodCall: aNode [

	self visitExprMethodCall: aNode
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprNullsafePropertyFetch: aNode [

	self visitExprPropertyFetch: aNode
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprPropertyFetch: aNode [
	"$o->p: an access to an attribute p"

	self reading: [ self visit: (aNode at: 'var') ].
	self member: aNode in: (self receiverNamesOf: (aNode at: 'var')) invocation: false
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprStaticCall: aNode [
	"X::m(), self::m(), parent::m(), static::m()"

	self staticMember: aNode invocation: true.
	self reading: [ self visit: (aNode at: 'args') ]
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitExprStaticPropertyFetch: aNode [
	"X::$p"

	self staticMember: aNode invocation: false
]

{ #category : 'visiting - variables' }
JsonASTToFamixPHPVisitor >> visitExprVariable: aNode [
	"The name of a variable variable ($$x) is an expression, not a String: not handled yet. In a behaviour, the variable is accessed"

	| name |
	name := aNode at: 'name'.
	name isString ifFalse: [ ^ self ].
	currentBehaviour ifNil: [ ^ self globalNamed: name ].
	self
		anchor: (model newAccess
				 accessor: currentBehaviour;
				 variable: (self variableNamed: name in: currentBehaviour from: aNode);
				 isWrite: writing;
				 yourself)
		from: aNode
]

{ #category : 'api' }
JsonASTToFamixPHPVisitor >> visitFile: aFileReference ast: statements [

	fileName := (aFileReference relativeTo: model rootFolder asFileReference) pathString.
	currentNamespace := nil.
	currentType := nil.
	currentBehaviour := nil.
	writing := false.
	self visit: statements
]

{ #category : 'visiting' }
JsonASTToFamixPHPVisitor >> visitNode: aNode [
	"All compound assignments (Expr_AssignOp_Concat, Expr_AssignOp_Plus...) are visited as assignments"

	| nodeType selector |
	nodeType := aNode at: 'nodeType'.
	(nodeType beginsWith: 'Expr_AssignOp_') ifTrue: [ ^ self visitExprAssign: aNode ].
	selector := ('visit' , (nodeType copyWithout: $_) , ':') asSymbol.
	(self respondsTo: selector) ifTrue: [ ^ self perform: selector with: aNode ].
	self visitChildren: aNode
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitParam: aNode [
	"A parameter of a constructor with a visibility (flags) is also an attribute of the class: constructor promotion. The default value is visited"

	| name parameter attribute |
	name := (aNode at: 'var') at: 'name'.
	parameter := (self anchor: (model newParameterNamed: name) from: aNode) parentBehaviouralEntity: self currentBehaviour.
	self typeOf: parameter from: (aNode at: 'type').
	self visit: (aNode at: 'default').
	(aNode at: 'flags') = 0 ifTrue: [ ^ self ].
	attribute := (self anchor: (model newAttributeNamed: name) from: aNode)
		             parentType: self currentBehaviour parentType;
		             visibility: (self visibilityFrom: (aNode at: 'flags'));
		             yourself.
	self typeOf: attribute from: (aNode at: 'type')
]

{ #category : 'visiting - variables' }
JsonASTToFamixPHPVisitor >> visitStmtCatch: aNode [
	"The caught types are referenced; the variable is written"

	currentBehaviour ifNotNil: [ (aNode at: 'types') do: [ :typeName | self referTo: typeName kinds: self classKinds ] ].
	self writing: [ self visit: (aNode at: 'var') ].
	self visit: (aNode at: 'stmts')
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtClass: aNode [
	"An anonymous class (new class {...}) has no name: not handled yet"

	| class flags |
	(aNode at: 'name') ifNil: [ ^ self ].
	class := self visitType: model newClass from: aNode.
	flags := aNode at: 'flags'.
	class isAbstract: (flags anyMask: self class modifierAbstract).
	class isFinal: (flags anyMask: self class modifierFinal)
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtClassConst: aNode [

	| flags |
	flags := aNode at: 'flags'.
	(aNode at: 'consts') do: [ :constant |
			| attribute |
			attribute := self declare: model newAttribute from: constant.
			self commentsOf: aNode to: attribute.
			attribute
				parentType: currentType;
				visibility: (self visibilityFrom: flags);
				isClassSide: true;
				isConstant: true ]
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtClassMethod: aNode [

	| method flags |
	method := self declare: model newMethod from: aNode.
	flags := aNode at: 'flags'.
	method
		parentType: currentType;
		visibility: (self visibilityFrom: flags);
		isClassSide: (flags anyMask: self class modifierStatic);
		isAbstract: (flags anyMask: self class modifierAbstract);
		isFinal: (flags anyMask: self class modifierFinal).
	method name = '__construct' ifTrue: [ method kind: #constructor ].
	self visitBehaviour: method from: aNode
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtConst: aNode [
	"const X = 1; in a namespace or at the top of a file"

	(aNode at: 'consts') do: [ :constant |
			| global |
			global := self declare: model newGlobalVariable from: constant.
			self commentsOf: aNode to: global.
			global
				parentScope: self currentNamespace;
				isConstant: true ]
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtEnum: aNode [

	self visitType: model newEnum from: aNode
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtEnumCase: aNode [

	(self declare: model newEnumValue from: aNode) parentEnum: currentType
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtFunction: aNode [

	| function |
	function := self declare: model newFunction from: aNode.
	function functionOwner: self currentNamespace.
	self visitBehaviour: function from: aNode
]

{ #category : 'visiting - variables' }
JsonASTToFamixPHPVisitor >> visitStmtGlobal: aNode [
	"global $x; in a behaviour: $x is the global variable, not a local one"

	(aNode at: 'vars') do: [ :variable |
			(declaredGlobals at: self currentBehaviour ifAbsentPut: [ Set new ]) add: (variable at: 'name').
			self globalNamed: (variable at: 'name') ]
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtInterface: aNode [

	self visitType: model newInterface from: aNode
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtNamespace: aNode [
	"A namespace without name is the global namespace: its statements are in no namespace"

	(aNode at: 'name') ifNil: [ ^ self visit: (aNode at: 'stmts') ].
	currentNamespace := self namespaceNamed: ((aNode at: 'name') at: 'name').
	[ self visit: (aNode at: 'stmts') ] ensure: [ currentNamespace := nil ]
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtProperty: aNode [

	| flags |
	flags := aNode at: 'flags'.
	(aNode at: 'props') do: [ :property |
			| attribute |
			attribute := self declare: model newAttribute from: property.
			self commentsOf: aNode to: attribute.
			attribute
				parentType: currentType;
				visibility: (self visibilityFrom: flags);
				isClassSide: (flags anyMask: self class modifierStatic).
			self typeOf: attribute from: (aNode at: 'type') ]
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitStmtTrait: aNode [

	self visitType: model newTrait from: aNode
]

{ #category : 'visiting - references' }
JsonASTToFamixPHPVisitor >> visitStmtTraitUse: aNode [
	"Trait adaptations (insteadof, as) are not handled yet"

	(aNode at: 'traits') do: [ :traitName |
			(self unresolved: (model newTraitUsage user: currentType) from: traitName)
				names: (self namesOf: traitName);
				kinds: { FamixPHPTrait };
				setter: #trait: ]
]

{ #category : 'visiting - declarations' }
JsonASTToFamixPHPVisitor >> visitType: aType from: aNode [
	"The namespace is both the package and the container of the type, which qualifies its mooseName"

	self declare: aType from: aNode.
	aType
		parentPackage: self currentNamespace;
		typeContainer: self currentNamespace.
	currentType := aType.
	[
		self superTypesOf: aType from: aNode.
		self visit: (aNode at: 'stmts') ] ensure: [ currentType := nil ].
	^ aType
]

{ #category : 'private - references' }
JsonASTToFamixPHPVisitor >> writing: aBlock [

	| previous |
	previous := writing.
	writing := true.
	aBlock ensure: [ writing := previous ]
]
