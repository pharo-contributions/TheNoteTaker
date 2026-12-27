Extension { #name : 'RubTextFieldMorph' }

{ #category : '*TheNoteTaker-Morphic' }
RubTextFieldMorph >> updateChooser [
	"Only typing opens the completion: text set by the program, in a field without keyboard focus, closes it instead of opening it.
	TheNoteTaker override: in Rubric any change of the text opened the chooser, which stayed in the world when the field was not shown"

	entryCompletion ifNil: [ ^ self ].
	self textArea hasKeyboardFocus ifFalse: [ ^ entryCompletion closeChooser ].
	self openChooser
]
