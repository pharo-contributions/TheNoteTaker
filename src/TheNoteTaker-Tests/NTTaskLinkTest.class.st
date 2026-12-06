"
I test the parsing of the @task(id) links of a note text (NTTaskLink).
"
Class {
	#name : 'NTTaskLinkTest',
	#superclass : 'TestCase',
	#category : 'TheNoteTaker-Tests',
	#package : 'TheNoteTaker-Tests'
}

{ #category : 'tests' }
NTTaskLinkTest >> testAllIn [

	| links |
	links := NTTaskLink allIn: 'See @task(Note taker) and @task( Week ).'.
	self assert: (links collect: [ :each | each id ]) equals: #( 'Note taker' 'Week' ).
	self assert: links first interval equals: (5 to: 21)
]

{ #category : 'tests' }
NTTaskLinkTest >> testEmptyOrUnclosedIsNotALink [

	self assert: (NTTaskLink allIn: '@task() @task( ) @task(Week') isEmpty.
	self assert: (NTTaskLink allIn: '@task(We
ek)') isEmpty
]

{ #category : 'tests' }
NTTaskLinkTest >> testInAt [

	| text |
	text := 'See @task(Week) now'.
	self assert: (NTTaskLink in: text at: 5) id equals: 'Week'.
	self assert: (NTTaskLink in: text at: 16) id equals: 'Week'.
	self assert: (NTTaskLink in: text at: 3) isNil.
	self assert: (NTTaskLink in: text at: 18) isNil
]

{ #category : 'tests' }
NTTaskLinkTest >> testPartialIdBefore [

	| text |
	text := 'a @task(Wee'.
	self assert: (NTTaskLink partialIdBefore: text size + 1 in: text) equals: 'Wee'.
	self assert: (NTTaskLink partialIdBefore: 9 in: text) equals: ''.
	self assert: (NTTaskLink partialIdBefore: 3 in: text) isNil.
	self assert: (NTTaskLink partialIdBefore: 12 in: '@task(Week) x') isNil
]

{ #category : 'tests' }
NTTaskLinkTest >> testWriteId [

	self assert: (NTTaskLink writeId: 'Week') equals: '@task(Week)'
]
