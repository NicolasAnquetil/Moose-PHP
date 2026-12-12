"
I resolve the symbols of the PHP model: FamixPHPResolver finds the targets of the references the visitor recorded, creating stubs for names declared outside the project.

Collaborators: FamixPHPImporter (my context: `famixModel`, `unresolvedReferences`, `errorHandler`), FamixPHPResolver.

Invariants:
- I run after FamixPHPASTToFamixStep: the importer holds the model and its unresolved references.
- the resolver records its errors in the importer's error handler, each with the reference's context: one unresolved reference does not stop the others.

Main API: the last of FamixPHPImporter>>#importSteps; `#runOn: anImporter`.
"
Class {
	#name : 'FamixPHPResolveSymbolsStep',
	#superclass : 'ProjectImportResolveSymbolsStep',
	#category : 'Famix-PHP-Importer-Steps',
	#package : 'Famix-PHP-Importer',
	#tag : 'Steps'
}

{ #category : 'running' }
FamixPHPResolveSymbolsStep >> runOn: anImporter [

	(FamixPHPResolver on: anImporter famixModel)
		errorHandler: anImporter errorHandler;
		resolve: anImporter unresolvedReferences
]
