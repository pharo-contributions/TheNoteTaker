"
I am signaled by `NTContactRepository>>#save:at:` when the contact to save has its file in another folder than the repository: a contact belongs to one address book.
"
Class {
	#name : 'NTContactFolderError',
	#superclass : 'Error',
	#category : 'TheNoteTaker-Contacts-Model',
	#package : 'TheNoteTaker-Contacts',
	#tag : 'Model'
}

{ #category : 'instances' }
NTContactFolderError class >> instanceAnotherFolder [

	<sampleInstance>
	^ self new
		  messageText: 'The contact ''Marcus Denker'' belongs to another folder';
		  yourself
]
