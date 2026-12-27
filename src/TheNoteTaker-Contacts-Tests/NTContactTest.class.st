"
I test `NTContact`: its name and the id made from a name.
"
Class {
	#name : 'NTContactTest',
	#superclass : 'TestCase',
	#category : 'TheNoteTaker-Contacts-Tests',
	#package : 'TheNoteTaker-Contacts-Tests'
}

{ #category : 'tests' }
NTContactTest >> testAddEmailKeepsItsLabel [

	| contact |
	contact := NTContact new.
	contact addEmail: 'marcus@inria.fr' label: 'work'.
	self assert: contact emails asArray equals: { NTLabeledValue label: 'work' value: 'marcus@inria.fr' }
]

{ #category : 'tests - completing' }
NTContactTest >> testCompleteFromAddsTheMissingPhonesAndEmails [

	| contact other |
	contact := NTContact instanceMarcus.
	other := NTContact new.
	other addPhone: '+33 1 11 11 11 11' label: 'home'.
	other addEmail: 'marcus@example.org' label: 'home'.
	self assert: (contact completeFrom: other).
	self assert: (contact phones collect: [ :each | each value ]) asArray equals: #( '+33 6 00 00 00 00' '+33 1 11 11 11 11' ).
	self assert: (contact emails collect: [ :each | each value ]) asArray equals: #( 'marcus@inria.fr' 'marcus@example.org' )
]

{ #category : 'tests - completing' }
NTContactTest >> testCompleteFromIgnoresPhonesAndEmailsWrittenDifferently [
	"Spaces and punctuation do not make another number, nor capitals another email"

	| contact other |
	contact := NTContact instanceMarcus.
	other := NTContact new.
	other addPhone: '+33-6.00.00.0000' label: 'home'.
	other addEmail: 'Marcus@Inria.fr' label: 'home'.
	self deny: (contact completeFrom: other).
	self assert: contact phones size equals: 1.
	self assert: contact emails size equals: 1
]

{ #category : 'tests' }
NTContactTest >> testEmptyDisplayNameGivesBackTheComputedName [

	| contact |
	contact := NTContact new
		           givenName: 'Marcus';
		           familyName: 'Denker';
		           displayName: '';
		           yourself.
	self assert: contact name equals: 'Marcus Denker'
]

{ #category : 'tests' }
NTContactTest >> testIdFromAnEmptyName [

	self assert: (NTContact idFromName: ' , ') equals: 'contact'
]

{ #category : 'tests' }
NTContactTest >> testIdFromNameIsLowercaseWithHyphens [

	self assert: (NTContact idFromName: 'Marcus Denker') equals: 'marcus-denker'
]

{ #category : 'tests' }
NTContactTest >> testIdFromNameKeepsAccentedLetters [

	self assert: (NTContact idFromName: 'Stéphane Ducasse') equals: 'stéphane-ducasse'
]

{ #category : 'tests' }
NTContactTest >> testIdFromNameKeepsOnlyLettersAndDigits [

	self assert: (NTContact idFromName: ' O''Neil,  Ann 2nd ') equals: 'o-neil-ann-2nd'
]

{ #category : 'tests' }
NTContactTest >> testNameIsTheDisplayNameWhenItIsSet [

	| contact |
	contact := NTContact new
		           givenName: 'Marcus';
		           familyName: 'Denker';
		           displayName: 'Prof. Marcus Denker';
		           yourself.
	self assert: contact name equals: 'Prof. Marcus Denker'
]

{ #category : 'tests' }
NTContactTest >> testNameIsTheGivenThenTheFamilyName [

	| contact |
	contact := NTContact new
		           givenName: 'Marcus';
		           familyName: 'Denker';
		           yourself.
	self assert: contact name equals: 'Marcus Denker'
]

{ #category : 'tests' }
NTContactTest >> testNameWithOnlyAFamilyName [

	| contact |
	contact := NTContact new
		           familyName: 'Denker';
		           yourself.
	self assert: contact name equals: 'Denker'
]

{ #category : 'tests' }
NTContactTest >> testNewContactHasNoValues [

	| contact |
	contact := NTContact new.
	self assertEmpty: contact emails.
	self assertEmpty: contact phones.
	self assertEmpty: contact addresses.
	self assertEmpty: contact websites.
	self assertEmpty: contact otherFields.
	self assertEmpty: contact notes
]
