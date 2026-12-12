Extension { #name : 'FamixPHPClass' }

{ #category : '*Famix-PHP-Importer' }
FamixPHPClass >> superTypesForLookup [
	"Used traits, then the superclass, then implemented interfaces (for their constants)"

	^ (self traitUsages collect: [ :usage | usage trait ] as: Array)
	  , (self superInheritances collect: [ :inheritance | inheritance superclass ] as: Array)
	  , (self interfaceImplementations collect: [ :implementation | implementation interface ] as: Array)
]
