Extension { #name : 'SpMorphicTextAdapter' }

{ #category : '*TheNoteTaker-Morphic' }
SpMorphicTextAdapter >> removeClickActions [
	"Forget the blocks given to whenCommandClickedFrom:to:do:"

	self widgetDo: [ :aWidget |
			aWidget textArea text
				removeAttributesThat: [ :each | each class == TextAction ]
				replaceAttributesThat: [ :each | false ]
				by: [ :each | each ] ]
]

{ #category : '*TheNoteTaker-Morphic' }
SpMorphicTextAdapter >> whenCommandClickedFrom: start to: stop do: aBlock [
	"Run aBlock on a Cmd+click (or Ctrl+click) on the characters from start to stop; a plain click still places the cursor.
	The text area opens its menu on Cmd+click unless an action of the text takes the click: a mouse handler of the presenter comes too late"

	self widgetDo: [ :aWidget |
			aWidget textArea text
				addAttribute: (TextAction new
						 actOnClickBlock: [ :attribute :event |
								 (event commandKeyPressed or: [ event controlKeyPressed ])
									 ifTrue: [
											 aBlock value.
											 true ]
									 ifFalse: [ false ] ];
						 yourself)
				from: start
				to: stop ]
]
