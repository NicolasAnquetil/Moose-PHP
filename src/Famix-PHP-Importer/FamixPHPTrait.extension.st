Extension { #name : 'FamixPHPTrait' }

{ #category : '*Famix-PHP-Importer' }
FamixPHPTrait >> superTypesForLookup [
	"The traits it uses"

	^ self traitUsages collect: [ :usage | usage trait ] as: Array
]
