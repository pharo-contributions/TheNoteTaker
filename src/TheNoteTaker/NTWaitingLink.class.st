"
I am the person a task item waits for, `@waitingOthers(id)`. I am a link only when id is the id of a contact; otherwise I am a name written by hand, plain text as before contacts existed: I am not underlined, and opening me does nothing (`helpFor:` answers nil). See `NTLink`.

## Examples

```
NTWaitingLink instanceAnne
```
"
Class {
	#name : 'NTWaitingLink',
	#superclass : 'NTLink',
	#category : 'TheNoteTaker',
	#package : 'TheNoteTaker'
}

{ #category : 'completion' }
NTWaitingLink class >> chooserIn: anEditor [

	^ anEditor newContactLinkChooser
]

{ #category : 'ui' }
NTWaitingLink class >> chooserTitle [
	"The title of the dialog that chooses what I link to"

	^ 'Link to contact'
]

{ #category : 'instances' }
NTWaitingLink class >> instanceAnne [

	<sampleInstance>
	^ (self allIn: 'Review the paper @waitingOthers(anne-dupont)') first
]

{ #category : 'accessing' }
NTWaitingLink class >> prefix [

	^ '@waitingOthers('
]

{ #category : 'opening' }
NTWaitingLink class >> repositoryIn: anEditor [

	^ anEditor contactsRepository
]

{ #category : 'printing' }
NTWaitingLink >> helpFor: aContactOrNil [
	"Without contact of my id, I am a name written by hand: no help, I am not shown as a link"

	^ aContactOrNil ifNotNil: [ :contact | 'Waiting for {1} (Cmd+click to open)' format: { contact name } ]
]

{ #category : 'opening' }
NTWaitingLink >> openIn: anEditor [

	^ anEditor openWaitingLink: self
]

{ #category : 'opening' }
NTWaitingLink >> targetIn: anEditor [

	^ anEditor contactWithId: id
]
