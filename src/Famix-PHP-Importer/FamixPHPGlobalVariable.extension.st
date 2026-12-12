Extension { #name : 'FamixPHPGlobalVariable' }

{ #category : '*Famix-PHP-Importer' }
FamixPHPGlobalVariable >> declaredIn: aNamespace [
	"Places the receiver in aNamespace (nil: the global namespace)"

	self parentScope: aNamespace
]
