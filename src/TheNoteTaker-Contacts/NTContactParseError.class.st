"
I am signaled by `NTContactReader` when a contact file cannot be read. I know the line where reading failed (`lineNumber`); my message text says why. `NTContactRepository>>#loadContacts` catches me and lists the file in its `unreadableFiles`.
"
Class {
	#name : 'NTContactParseError',
	#superclass : 'Error',
	#instVars : [
		'lineNumber'
	],
	#category : 'TheNoteTaker-Contacts-In-Out',
	#package : 'TheNoteTaker-Contacts',
	#tag : 'In-Out'
}

{ #category : 'instances' }
NTContactParseError class >> instanceFieldsNotClosed [

	<sampleInstance>
	^ self new
		  lineNumber: 1;
		  messageText: 'line 1: fields not closed by "}"';
		  yourself
]

{ #category : 'accessing' }
NTContactParseError >> lineNumber [

	^ lineNumber
]

{ #category : 'accessing' }
NTContactParseError >> lineNumber: anInteger [

	lineNumber := anInteger
]
