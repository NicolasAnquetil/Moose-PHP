Extension { #name : 'FamixPHPInterface' }

{ #category : '*Famix-PHP-Importer' }
FamixPHPInterface >> superTypesForLookup [
	"The interfaces it extends"

	^ self superInheritances collect: [ :inheritance | inheritance superclass ] as: Array
]
