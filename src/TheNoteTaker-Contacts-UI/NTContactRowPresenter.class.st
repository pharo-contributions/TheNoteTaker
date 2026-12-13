"
I am a row of the form of a contact: a label menu, the inputs of one value and a remove button. My subclasses give the inputs: `NTLabeledValueRowPresenter` (an email or a phone), `NTPostalAddressRowPresenter` and `NTWebsiteRowPresenter` (no label).

## Examples

```
NTLabeledValueRowPresenter instanceWorkEmail
```

## Usage

1. `NTContactEditorPresenter>>#newRow:labels:` creates me, gives me my labels and connects me: `whenChangedDo:` applies the form, `whenRemoveRequestedDo:` removes me.
2. I run the change block when a label is chosen, or when Enter is pressed in an input or the input is left (`notifyChange`).
3. The form reads my value back when it applies its changes; I am left out when `isEmpty`.

A label that is not in my labels (from an import) is added to them, so that it is kept.
"
Class {
	#name : 'NTContactRowPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'labelList',
		'removeButton',
		'removeBlock',
		'changeBlock'
	],
	#category : 'TheNoteTaker-Contacts-UI',
	#package : 'TheNoteTaker-Contacts-UI'
}

{ #category : 'initialization' }
NTContactRowPresenter >> connectPresenters [

	labelList whenSelectedItemChangedDo: [ self notifyChange ].
	self inputs do: [ :each |
			each whenSubmitDo: [ :text | self notifyChange ].
			each eventHandler whenFocusLostDo: [ self notifyChange ] ]
]

{ #category : 'layout' }
NTContactRowPresenter >> defaultLayout [

	| row |
	row := SpBoxLayout newLeftToRight
		       spacing: 4;
		       add: labelList width: 90;
		       yourself.
	self inputs do: [ :each | row add: each ].
	^ row
		  add: removeButton width: 28;
		  yourself
]

{ #category : 'initialization' }
NTContactRowPresenter >> initializeInputs [
	"Create the inputs of my value"

	self subclassResponsibility
]

{ #category : 'initialization' }
NTContactRowPresenter >> initializePresenters [

	labelList := self newDropList
		             display: [ :each | each ];
		             yourself.
	removeButton := self newButton
		                icon: (self iconNamed: #remove);
		                help: 'Remove';
		                action: [ removeBlock ifNotNil: [ removeBlock value: self ] ];
		                yourself.
	self initializeInputs
]

{ #category : 'accessing' }
NTContactRowPresenter >> inputs [
	"Answer the text inputs of my value"

	^ self subclassResponsibility
]

{ #category : 'testing' }
NTContactRowPresenter >> isEmpty [
	"Answer whether nothing is typed in my inputs: such a row is not saved"

	^ self inputs allSatisfy: [ :each | each text asString trimBoth isEmpty ]
]

{ #category : 'accessing' }
NTContactRowPresenter >> label [

	^ labelList selectedItem
]

{ #category : 'accessing' }
NTContactRowPresenter >> label: aString [
	"Select aString in my labels, adding it when it is not one of them (from an import)"

	aString ifNil: [ ^ self ].
	(labelList items includes: aString) ifFalse: [ labelList items: (labelList items copyWith: aString) ].
	labelList selectItem: aString
]

{ #category : 'accessing' }
NTContactRowPresenter >> labelList [

	^ labelList
]

{ #category : 'accessing' }
NTContactRowPresenter >> labels: aCollection [
	"Offer the labels of aCollection, the first one selected"

	labelList items: aCollection.
	labelList selectIndex: 1
]

{ #category : 'private' }
NTContactRowPresenter >> notifyChange [

	changeBlock ifNotNil: [ changeBlock value ]
]

{ #category : 'accessing' }
NTContactRowPresenter >> removeButton [

	^ removeButton
]

{ #category : 'layout' }
NTContactRowPresenter >> rowHeight [
	"Answer the height my owner gives me"

	^ 28
]

{ #category : 'api - focus' }
NTContactRowPresenter >> takeKeyboardFocus [

	self inputs first takeKeyboardFocus
]

{ #category : 'events' }
NTContactRowPresenter >> whenRemoveRequestedDo: aBlock [
	"aBlock is run with me by the remove button"

	removeBlock := aBlock
]

{ #category : 'events' }
NTContactRowPresenter >> whenValueChangedDo: aBlock [
	"aBlock is run when a label is chosen, or when Enter is pressed in an input or the input is left"

	changeBlock := aBlock
]
