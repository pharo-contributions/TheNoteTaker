"
I say what a text field proposes while the user types, and what a choice does to its text. I know nothing of the backend that shows the list, unlike `EntryCompletion`, which is Morphic.
A field receives me with `completion:`.

## Examples

```
SpTextCompletion exampleColorNames
```

## Design Rationale

- I give the typed text back with the choice (`completedText:`), so that a field holding several words can complete only the last one. The presenter does not have to remember what was typed.
- The text changes once per choice, straight to the completed text. With `entryCompletion:`, the field first shows the chosen item alone, and asks again for proposals in between.
- I wait in TheNoteTaker until Spec has a completion independent of the backend.

## Usage

1. A presenter creates me with `items:`, and with `completedText:` when a choice must not replace the whole text, and gives me to a field with `SpTextInputFieldPresenter>>completion:`.
2. Each time the field is built, its adapter receives me in `completeWith:`. A backend supports me by implementing that message.
3. While the user types, the adapter asks me `itemsFor:`; when the user chooses, it sends me `choose:after:in:`.
"
Class {
	#name : 'SpTextCompletion',
	#superclass : 'Object',
	#instVars : [
		'itemsBlock',
		'completedTextBlock'
	],
	#category : 'TheNoteTaker-Spec',
	#package : 'TheNoteTaker-Spec'
}

{ #category : 'examples' }
SpTextCompletion class >> exampleColorNames [
	"Type b: the field proposes black, blue and brown"

	<example>
	^ SpTextInputFieldPresenter new
		  placeholder: 'A color';
		  completion: self instanceColorNames;
		  open
]

{ #category : 'instances' }
SpTextCompletion class >> instanceColorNames [

	<sampleInstance>
	^ self items: [ :typed | #( 'black' 'blue' 'brown' 'green' 'red' ) select: [ :each | each beginsWith: typed ] ]
]

{ #category : 'instance creation' }
SpTextCompletion class >> items: aBlock [
	"aBlock receives the typed text and answers the strings to propose"

	^ self new
		  items: aBlock;
		  yourself
]

{ #category : 'api - backend' }
SpTextCompletion >> choose: anItem after: aString in: aTextInput [
	"The user chose anItem proposed for aString, the text typed in aTextInput"

	aTextInput text: (completedTextBlock value: anItem value: aString)
]

{ #category : 'api' }
SpTextCompletion >> completedText: aBlock [
	"aBlock receives the chosen item and the text typed before, and answers the new text of the field. By default the item replaces the whole text"

	completedTextBlock := aBlock
]

{ #category : 'initialization' }
SpTextCompletion >> initialize [

	super initialize.
	itemsBlock := [ :typed | #(  ) ].
	completedTextBlock := [ :item :typed | item ]
]

{ #category : 'api' }
SpTextCompletion >> items: aBlock [
	"aBlock receives the typed text and answers the strings to propose"

	itemsBlock := aBlock
]

{ #category : 'api - backend' }
SpTextCompletion >> itemsFor: aString [

	^ itemsBlock value: aString
]
