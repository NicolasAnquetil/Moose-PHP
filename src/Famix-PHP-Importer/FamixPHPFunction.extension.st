Extension { #name : 'FamixPHPFunction' }

{ #category : '*Famix-PHP-Importer' }
FamixPHPFunction >> declaredIn: aNamespace [
	"Places the receiver in aNamespace (nil: the global namespace)"

	self functionOwner: aNamespace
]

{ #category : '*Famix-PHP-Importer' }
FamixPHPFunction >> isClosure [
	"A closure or arrow function: the importer names it {closure}, which no declared PHP function can be named"

	^ name = '{closure}'
]
