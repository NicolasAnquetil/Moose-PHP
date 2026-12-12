"
I build the FamixPHPModel from the ASTs the get-AST step wrote: I create the model (root folder: the source folder), then for each source file read its JSON AST, visit it into the model with JsonASTToFamixPHPVisitor and drop it, so that only one AST is in memory at a time. There is no intermediate representation.

Collaborators: FamixPHPImporter (my context: `sourceFolder`, `sourceFiles`, `workFolder`, `errorHandler`; I set its `famixModel` and `unresolvedReferences`), FamixPHPGetASTStep (where its files are), NeoJSONReader, JsonASTToFamixPHPVisitor, FamixPHPModel.

Invariants:
- the AST of the source file at index i of `sourceFiles` is in `<i>.json` of the work folder; a file the parser could not parse has `<i>.error` instead, recorded as an error of that file.
- each file is visited in the error context of its path: an error in one file leaves the others imported.

Main API: in FamixPHPImporter>>#importSteps, after FamixPHPGetASTStep; `#runOn: anImporter`.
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
	"Creates the Famix model and visits the AST of each source file into it, reading one AST at a time; keeps the references the visitor could not resolve"

	| model visitor |
	model := FamixPHPModel new
		         name: anImporter sourceFolder basename;
		         rootFolder: anImporter sourceFolder fullName;
		         yourself.
	anImporter famixModel: model.
	visitor := JsonASTToFamixPHPVisitor on: model.
	anImporter sourceFiles withIndexDo: [ :sourceFile :index |
			anImporter errorHandler handleErrorsFor: 'file:' , sourceFile fullName running: [
					self
						visitFileAt: index
						of: sourceFile
						in: anImporter workFolder
						with: visitor ] ].
	anImporter unresolvedReferences: visitor unresolvedReferences
]

{ #category : 'private' }
FamixPHPASTToFamixStep >> visitFileAt: anIndex of: sourceFile in: workFolder with: visitor [
	"The parser wrote the AST of sourceFile, or why it could not parse it"

	| errorFile |
	errorFile := FamixPHPGetASTStep errorFileAt: anIndex in: workFolder.
	errorFile exists ifTrue: [ ^ self error: 'PHP parser: ' , errorFile contents ].
	visitor visitFile: sourceFile ast: (NeoJSONReader fromString: (FamixPHPGetASTStep astFileAt: anIndex in: workFolder) contents)
]
