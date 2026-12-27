"
I also test what the text field does with the completion once it is built, through its Morphic adapter and without its widget.
"
Class {
	#name : 'SpTextCompletionTest',
	#superclass : 'TestCase',
	#category : 'TheNoteTaker-Spec-Tests',
	#package : 'TheNoteTaker-Spec-Tests'
}

{ #category : 'helpers' }
SpTextCompletionTest >> newCompletion [

	^ SpTextCompletion items: [ :typed | #( 'pharo' 'spec' 'spectacle' ) select: [ :each | each beginsWith: typed ] ]
]

{ #category : 'tests - backend' }
SpTextCompletionTest >> testBackendProposesTheItemsAndCompletesTheText [

	| input window backendCompletion |
	input := SpTextInputFieldPresenter new.
	window := input open.
	[
		backendCompletion := input adapter newEntryCompletionFor:
			                     (self newCompletion completedText: [ :item :typed | typed , '>' , item ]).
		self assert: (backendCompletion filteredValuesWith: 'spe') asArray equals: #( 'spec' 'spectacle' ).
		backendCompletion choose: 'spec'.
		self assert: input text equals: 'spe>spec' ] ensure: [ window close ]
]

{ #category : 'tests' }
SpTextCompletionTest >> testChosenItemReplacesTheText [

	| input |
	input := SpTextInputFieldPresenter new.
	input text: 'spe'.
	self newCompletion choose: 'spec' after: 'spe' in: input.
	self assert: input text equals: 'spec'
]

{ #category : 'tests' }
SpTextCompletionTest >> testCompletedTextKeepsWhatWasTypedBefore [

	| input |
	input := SpTextInputFieldPresenter new.
	self newCompletion
		completedText: [ :item :typed | (typed copyUpToLast: Character space) , ' ' , item ];
		choose: 'spec' after: 'pharo spe' in: input.
	self assert: input text equals: 'pharo spec'
]

{ #category : 'tests' }
SpTextCompletionTest >> testItemsDependOnTheTypedText [

	self assert: (self newCompletion itemsFor: 'spe') asArray equals: #( 'spec' 'spectacle' ).
	self assert: (self newCompletion itemsFor: 'x') asArray equals: #(  )
]
