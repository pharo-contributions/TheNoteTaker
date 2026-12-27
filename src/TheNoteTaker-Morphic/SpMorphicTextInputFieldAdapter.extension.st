Extension { #name : 'SpMorphicTextInputFieldAdapter' }

{ #category : '*TheNoteTaker-Morphic' }
SpMorphicTextInputFieldAdapter >> completeWith: aTextCompletion [
	"Propose the items of aTextCompletion while the user types.
	The field adds to the choose block a first change of the text, to the item alone: put back the block that only sets the completed text"

	self widgetDo: [ :aWidget |
			| entryCompletion chooseBlock |
			entryCompletion := self newEntryCompletionFor: aTextCompletion.
			chooseBlock := entryCompletion chooseBlock.
			aWidget entryCompletion: entryCompletion.
			entryCompletion chooseBlock: chooseBlock ]
]

{ #category : '*TheNoteTaker-Morphic' }
SpMorphicTextInputFieldAdapter >> newEntryCompletionFor: aTextCompletion [

	| typed |
	typed := ''.
	^ EntryCompletion new
		  dataSourceBlock: [ :text |
				  typed := text asString.
				  aTextCompletion itemsFor: typed ];
		  filterBlock: [ :item :text | true ];
		  chooseBlock: [ :item | aTextCompletion choose: item after: typed in: self presenter ];
		  yourself
]
