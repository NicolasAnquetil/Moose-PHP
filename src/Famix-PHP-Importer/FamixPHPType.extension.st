Extension { #name : 'FamixPHPType' }

{ #category : '*Famix-PHP-Importer' }
FamixPHPType >> declaredIn: aNamespace [
	"Places the receiver in aNamespace (nil: the global namespace)"

	self
		parentPackage: aNamespace;
		typeContainer: aNamespace
]

{ #category : '*Famix-PHP-Importer' }
FamixPHPType >> superTypesForLookup [
	"The types where a member not found in the receiver is looked up next, in PHP's order. None by default (primitive types)"

	^ #(  )
]
