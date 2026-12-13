"
I test the finding and writing of `NTContactLink`; what is shared with `NTTaskLink` is tested in `NTTaskLinkTest`.
"
Class {
	#name : 'NTContactLinkTest',
	#superclass : 'TestCase',
	#category : 'TheNoteTaker-Tests',
	#package : 'TheNoteTaker-Tests'
}

{ #category : 'tests' }
NTContactLinkTest >> testAllIn [

	| links |
	links := NTContactLink allIn: 'Ask @contact(marcus-denker) about @task(week).'.
	self assert: (links collect: [ :each | each id ]) equals: #( 'marcus-denker' ).
	self assert: links first interval equals: (5 to: 27)
]

{ #category : 'tests' }
NTContactLinkTest >> testPartialIdBefore [

	| text |
	text := 'Ask @contact(mar'.
	self assert: (NTContactLink partialIdBefore: text size + 1 in: text) equals: 'mar'.
	self assert: (NTTaskLink partialIdBefore: text size + 1 in: text) isNil
]

{ #category : 'tests' }
NTContactLinkTest >> testWriteId [

	self assert: (NTContactLink writeId: 'marcus-denker') equals: '@contact(marcus-denker)'
]
