"
I resolve the symbols of the PHP model: FamixPHPResolver finds the targets of the references the visitor recorded, creating stubs for names declared outside the project.

Collaborators: FamixPHPImporter (my context: `famixModel`, `unresolvedReferences`, `errorHandler`), FamixPHPResolver.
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
