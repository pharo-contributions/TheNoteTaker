"
I am a link to a contact, `@contact(id)`: id is the id of the contact (`NTContact>>#id`). Opening me shows the contact; when no contact has my id, opening me offers to create it (`NTTextLinks>>#openContactLink:`). See `NTLink`.

## Examples

```
NTContactLink instanceMarcus
```
"
Class {
	#name : 'NTContactLink',
	#superclass : 'NTLink',
	#category : 'TheNoteTaker',
	#package : 'TheNoteTaker'
}

{ #category : 'completion' }
NTContactLink class >> chooserIn: anEditor [

	^ anEditor newContactLinkChooser
]

{ #category : 'ui' }
NTContactLink class >> chooserTitle [
	"The title of the dialog that chooses what I link to"

	^ 'Link to contact'
]

{ #category : 'instances' }
NTContactLink class >> instanceMarcus [

	<sampleInstance>
	^ (self allIn: 'Ask @contact(marcus-denker)') first
]

{ #category : 'accessing' }
NTContactLink class >> prefix [

	^ '@contact('
]

{ #category : 'opening' }
NTContactLink class >> repositoryIn: anEditor [

	^ anEditor contactsRepository
]

{ #category : 'printing' }
NTContactLink >> helpFor: aContactOrNil [

	^ aContactOrNil
		  ifNil: [ 'No contact with id {1} (Cmd+click to create it)' format: { id } ]
		  ifNotNil: [ :contact | 'Contact {1} (Cmd+click to open)' format: { contact name } ]
]

{ #category : 'opening' }
NTContactLink >> openIn: anEditor [

	^ anEditor openContactLink: self
]

{ #category : 'opening' }
NTContactLink >> targetIn: anEditor [

	^ anEditor contactWithId: id
]
