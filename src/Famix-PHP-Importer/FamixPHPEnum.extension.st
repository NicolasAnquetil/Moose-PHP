Extension { #name : 'FamixPHPEnum' }

{ #category : '*Famix-PHP-Importer' }
FamixPHPEnum >> superTypesForLookup [
	"Used traits, then implemented interfaces (for their constants)"

	^ (self traitUsages collect: [ :usage | usage trait ] as: Array)
	  , (self interfaceImplementations collect: [ :implementation | implementation interface ] as: Array)
]
