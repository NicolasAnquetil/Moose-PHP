"
I build the FamixPHPModel from the JSON ASTs: I create the model (root folder: the source folder) and visit the AST of each file into it with JsonASTToFamixPHPVisitor, in the error context of its file. There is no intermediate representation.

Collaborators: FamixPHPImporter (my context: `sourceFolder`, `fileASTs`, `errorHandler`; I set its `famixModel` and `unresolvedReferences`), JsonASTToFamixPHPVisitor, FamixPHPModel.
"
Class {
	#name : 'FamixPHPASTToFamixStep',
	#superclass : 'ProjectImportASTToFamixStep',
	#category : 'Famix-PHP-Importer-Steps',
	#package : 'Famix-PHP-Importer',
	#tag : 'Steps'
}

{ #category : 'running' }
FamixPHPASTToFamixStep >> runOn: anImporter [
	"Creates the Famix model and visits the JSON AST of each file into it; keeps the references the visitor could not resolve"

	| model visitor |
	model := FamixPHPModel new
		         name: anImporter sourceFolder basename;
		         rootFolder: anImporter sourceFolder fullName;
		         yourself.
	anImporter famixModel: model.
	visitor := JsonASTToFamixPHPVisitor on: model.
	anImporter fileASTs do: [ :fileAST |
			anImporter errorHandler
				handleErrorsFor: 'file:' , fileAST key fullName
				running: [ visitor visitFile: fileAST key ast: fileAST value ] ].
	anImporter unresolvedReferences: visitor unresolvedReferences
]
