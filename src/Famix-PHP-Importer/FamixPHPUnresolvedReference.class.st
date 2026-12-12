"
I am a reference of the PHP code whose target is still to find: the Famix association is created (source and source anchor set), its target is not.

Created by JsonASTToFamixPHPVisitor, consumed by symbol resolution: find the entity, then `#resolveTo:` sets it in the association.

Collaborators: a Famix association (FamixPHPInheritance, Implementation, TraitUsage, EntityTyping, Reference, Access, Invocation).

Invariants:
- `names` are the names to look up, in this order, each a String:
  - fully qualified ('Lib\Base'), as nikic's NameResolver gives them;
  - an unqualified function or constant call has two: in the current namespace, then global ('App\strlen', 'strlen');
  - or 'self', 'parent', 'static', relative to `context`;
  - empty for a member of an object whose type is unknown (`$o->m()`).
- `memberName` is nil for a reference to a type, function or constant; for a member (`X::m()`, `X::C`, `X::$p`, `$o->m()`, `$o->p`), the member's name, and `names` name its type.
- `kinds` are the Famix classes the target can be an instance of.
- `context` is the behaviour or type where the reference occurs.

Main API:
- `#association`, `#names`, `#memberName`, `#kinds`, `#context`
- `#resolveTo: anEntity` sets the target of the association (sends `setter` to it)
"
Class {
	#name : 'FamixPHPUnresolvedReference',
	#superclass : 'Object',
	#instVars : [
		'association',
		'setter',
		'kinds',
		'names',
		'memberName',
		'context'
	],
	#category : 'Famix-PHP-Importer-Visitor',
	#package : 'Famix-PHP-Importer',
	#tag : 'Visitor'
}

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> association [

	^ association
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> association: anAssociation [

	association := anAssociation
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> context [

	^ context
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> context: anEntity [

	context := anEntity
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> kinds [

	^ kinds
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> kinds: famixClasses [

	kinds := famixClasses
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> memberName [

	^ memberName
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> memberName: aString [

	memberName := aString
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> names [

	^ names
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> names: strings [

	names := strings
]

{ #category : 'printing' }
FamixPHPUnresolvedReference >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << (association class name allButFirst: 8) << ' '.
	names do: [ :name | aStream << name ] separatedBy: [ aStream << '|' ].
	memberName ifNotNil: [ aStream << '::' << memberName ].
	aStream << ')'
]

{ #category : 'resolution' }
FamixPHPUnresolvedReference >> resolveTo: anEntity [

	association perform: setter with: anEntity
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> setter [

	^ setter
]

{ #category : 'accessing' }
FamixPHPUnresolvedReference >> setter: aSelector [

	setter := aSelector
]
