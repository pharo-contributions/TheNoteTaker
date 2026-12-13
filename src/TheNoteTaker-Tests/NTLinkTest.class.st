"
I test the class side of `NTLink` that works on all kinds of links.
"
Class {
	#name : 'NTLinkTest',
	#superclass : 'TestCase',
	#category : 'TheNoteTaker-Tests',
	#package : 'TheNoteTaker-Tests'
}

{ #category : 'tests' }
NTLinkTest >> testAllKindsInAreInTheirOrder [

	| links |
	links := NTLink allKindsIn: 'Ask @contact(marcus) about @task(week) and @contact(anne).'.
	self assert: (links collect: [ :each | each class ]) equals: {
			NTContactLink.
			NTTaskLink.
			NTContactLink }.
	self assert: (links collect: [ :each | each id ]) equals: #( 'marcus' 'week' 'anne' )
]

{ #category : 'tests' }
NTLinkTest >> testAnyKindAtAPosition [

	| text |
	text := 'Ask @contact(marcus) about @task(week).'.
	self assert: (NTLink anyIn: text at: 6) class equals: NTContactLink.
	self assert: (NTLink anyIn: text at: 30) class equals: NTTaskLink.
	self assert: (NTLink anyIn: text at: 2) isNil
]

{ #category : 'tests' }
NTLinkTest >> testKindTypedBefore [

	self assert: (NTLink kindTypedBefore: 12 in: 'a @contact(b') equals: NTContactLink.
	self assert: (NTLink kindTypedBefore: 9 in: 'a @task(b') equals: NTTaskLink.
	self assert: (NTLink kindTypedBefore: 3 in: 'a (b') isNil
]
