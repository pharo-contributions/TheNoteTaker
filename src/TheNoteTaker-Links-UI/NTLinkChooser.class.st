"
I let the user choose what a link goes to: a filter field and the items whose search strings include the filter, ignoring case. I know nothing of task lists nor contacts: `items:display:search:` gives me the items, how to show them and what to search in them.

## Examples

```
NTLinkChooser exampleColours
```

## Usage

`NTTextLinks>>#newTaskLinkChooser` and `NTTextLinks>>#newContactLinkChooser` create me, and open me as a dialog from the menu of a text (Link to task list…, Link to contact…) or when the ( of a link is typed. Enter in the filter or a double click chooses the selected item; Up and Down in the filter move the selection. `whenChosenDo:` gets the item chosen; `filter:` sets the filter.
"
Class {
	#name : 'NTLinkChooser',
	#superclass : 'SpPresenter',
	#instVars : [
		'filterInput',
		'acceptBlock',
		'displayBlock',
		'searchBlock',
		'title',
		'itemList',
		'itemsBlock'
	],
	#category : 'TheNoteTaker-Links-UI',
	#package : 'TheNoteTaker-Links-UI'
}

{ #category : 'examples' }
NTLinkChooser class >> exampleColours [
	"A chooser of a few words, filtered by what is typed"

	<example>
	^ self new
		  title: 'Link to colour' placeholder: 'Filter the colours';
		  items: [ #( 'red' 'green' 'blue' 'dark red' ) ] display: [ :each | each ] search: [ :each | { each } ];
		  whenChosenDo: [ :each | each inspect ];
		  openDialog
]

{ #category : 'actions' }
NTLinkChooser >> choose [
	"Give the selected item to the block of whenChosenDo: and close"

	| item |
	item := itemList selectedItem ifNil: [ ^ self ].
	self withWindowDo: [ :window | window close ].
	acceptBlock value: item
]

{ #category : 'initialization' }
NTLinkChooser >> connectPresenters [

	filterInput whenTextChangedDo: [ self refresh ].
	filterInput whenSubmitDo: [ :text | self choose ].
	filterInput
		addShortcutWith: [ :action |
				action
					shortcutKey: KeyboardKey down asKeyCombination;
					action: [ self moveSelectionBy: 1 ] ];
		addShortcutWith: [ :action |
				action
					shortcutKey: KeyboardKey up asKeyCombination;
					action: [ self moveSelectionBy: -1 ] ].
	itemList whenActivatedDo: [ :selection | self choose ]
]

{ #category : 'layout' }
NTLinkChooser >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: filterInput expand: false;
		  add: itemList;
		  yourself
]

{ #category : 'accessing' }
NTLinkChooser >> filter: aString [

	filterInput text: aString.
	self refresh
]

{ #category : 'accessing' }
NTLinkChooser >> filterInput [

	^ filterInput
]

{ #category : 'initialization' }
NTLinkChooser >> initializeDialogWindow: aDialog [

	aDialog
		title: title;
		initialExtent: 400 @ 320;
		addButton: 'Cancel' do: [ :presenter | presenter close ];
		addDefaultButton: 'Link' do: [ :presenter | self choose ]
]

{ #category : 'initialization' }
NTLinkChooser >> initializePresenters [

	acceptBlock := [ :item |  ].
	itemsBlock := [ #(  ) ].
	displayBlock := [ :item | item printString ].
	searchBlock := [ :item | { item printString } ].
	title := 'Link'.
	filterInput := self newTextInput.
	itemList := self newList
		            display: [ :item | displayBlock value: item ];
		            yourself
]

{ #category : 'accessing' }
NTLinkChooser >> itemList [

	^ itemList
]

{ #category : 'initialization' }
NTLinkChooser >> items: aBlock display: aDisplayBlock search: aSearchBlock [
	"aBlock answers the items to choose from, in their order; aDisplayBlock the string of an item; aSearchBlock the strings of an item the filter looks in"

	itemsBlock := aBlock.
	displayBlock := aDisplayBlock.
	searchBlock := aSearchBlock.
	self refresh
]

{ #category : 'private' }
NTLinkChooser >> matchingItems [
	"Answer the items whose search strings include the filter, ignoring case, in their order"

	| filter |
	filter := filterInput text asString trimBoth.
	filter ifEmpty: [ ^ itemsBlock value asArray ].
	^ itemsBlock value asArray select: [ :item |
		  (searchBlock value: item) anySatisfy: [ :each | each isNotNil and: [ each includesSubstring: filter caseSensitive: false ] ] ]
]

{ #category : 'private' }
NTLinkChooser >> moveSelectionBy: anInteger [

	| index |
	itemList items ifEmpty: [ ^ self ].
	index := itemList selection selectedIndex + anInteger max: 1.
	itemList selectIndex: (index min: itemList items size)
]

{ #category : 'private' }
NTLinkChooser >> refresh [

	itemList items: self matchingItems.
	itemList items ifNotEmpty: [ itemList selectIndex: 1 ]
]

{ #category : 'initialization' }
NTLinkChooser >> title: aTitle placeholder: aString [

	title := aTitle.
	filterInput placeholder: aString
]

{ #category : 'events' }
NTLinkChooser >> whenChosenDo: aBlock [
	"aBlock gets the item chosen"

	acceptBlock := aBlock
]
