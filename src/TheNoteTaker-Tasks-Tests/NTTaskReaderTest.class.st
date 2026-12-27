"
Tests of the task model and file format of the redesigned Todo part (TheNoteTaker-Tasks).
"
Class {
	#name : 'NTTaskReaderTest',
	#superclass : 'NTTaskTestCase',
	#category : 'TheNoteTaker-Tasks-Tests',
	#package : 'TheNoteTaker-Tasks-Tests'
}

{ #category : 'tests' }
NTTaskReaderTest >> testAbandonedStatusIsKept [

	| task |
	task := NTTaskReader read: (self text: '{
  "title" : "Old grant",
  "status" : "abandoned"
}

- [x] Draft @done(2026-10-21)
').
	self assert: task isAbandoned
]

{ #category : 'tests' }
NTTaskReaderTest >> testAtInsideWordIsNotKey [

	| item |
	item := NTTaskReader new readItemLine: '- [ ] Mail bob@inria.fr'.
	self assert: item title equals: 'Mail bob@inria.fr'.
	self assert: item annotations isEmpty
]

{ #category : 'tests' }
NTTaskReaderTest >> testBlankLinesBetweenItemsAreIgnored [

	| task |
	task := NTTaskReader read: (self text: '- [ ] a

- [ ] b
').
	self assert: task items size equals: 2
]

{ #category : 'tests - markdown' }
NTTaskReaderTest >> testBulletIsWrittenAsACheckbox [

	self
		assert: (NTTaskWriter writeItemsOf: (NTTaskReader read: '- pass on server'))
		equals: (NTTaskWriter writeItemsOf: (NTTaskReader read: '- [ ] pass on server'))
]

{ #category : 'tests' }
NTTaskReaderTest >> testEmptyCheckboxIsAnOpenItem [

	| task |
	task := NTTaskReader read: '- [] pass on server'.
	self assert: task items size equals: 1.
	self deny: task items first isDone.
	self assert: task items first title equals: 'pass on server'
]

{ #category : 'tests' }
NTTaskReaderTest >> testEmptyCheckboxIsWrittenAsACheckbox [

	self
		assert: (NTTaskWriter writeItemsOf: (NTTaskReader read: '- [] pass on server'))
		equals: (NTTaskWriter writeItemsOf: (NTTaskReader read: '- [ ] pass on server'))
]

{ #category : 'tests - errors' }
NTTaskReaderTest >> testEmptyTitleRaisesError [

	self should: [ NTTaskReader new readItemLine: '- [ ] @due(2026-11-15)' ] raise: NTTaskParseError
]

{ #category : 'tests - free text' }
NTTaskReaderTest >> testFreeTextAfterTheLastItemGoesToTheTask [

	| task |
	task := NTTaskReader read: '- [ ] a
Final remark.

'.
	self assert: task textAfter equals: 'Final remark.
' withUnixLineEndings
]

{ #category : 'tests - free text' }
NTTaskReaderTest >> testFreeTextBetweenItemsGoesToTheNextItem [

	| task |
	task := NTTaskReader read: '- [ ] a

Then later:
- [ ] b'.
	self assert: task items first textBefore equals: ''.
	self assert: task items second textBefore equals: '
Then later:
' withUnixLineEndings
]

{ #category : 'tests - free text' }
NTTaskReaderTest >> testFreeTextRoundTrip [

	| text |
	text := '### Week
Some context.

- [ ] a
  details
- [x] b @done(2026-11-04)

Then later:
- [ ] c
Final remark.
' withUnixLineEndings.
	self assert: (NTTaskWriter writeItemsOf: (NTTaskReader read: text)) equals: text
]

{ #category : 'tests' }
NTTaskReaderTest >> testHashInsideWordIsNotTag [

	| item |
	item := NTTaskReader new readItemLine: '- [ ] Learn C# today'.
	self assert: item title equals: 'Learn C# today'.
	self assert: item tags isEmpty
]

{ #category : 'tests - free text' }
NTTaskReaderTest >> testIndentedLineBeforeTheItemsIsFreeText [

	| task |
	task := NTTaskReader read: '  an indented line
- [ ] a'.
	self assert: task items first textBefore equals: '  an indented line
' withUnixLineEndings
]

{ #category : 'tests - free text' }
NTTaskReaderTest >> testIndentedLineBelowAnItemIsItsDescription [

	| task |
	task := NTTaskReader read: '- [ ] a
  details
- [ ] b'.
	self assert: task items first description equals: 'details'.
	self assert: task items second textBefore equals: ''
]

{ #category : 'tests - errors' }
NTTaskReaderTest >> testInvalidMetadataRaisesError [

	self
		should: [
				NTTaskReader read: (self text: '{
  title : x
}
') ]
		raise: NTTaskParseError
]

{ #category : 'tests - sloppy checkboxes' }
NTTaskReaderTest >> testLinkIsNotACheckbox [

	| items |
	items := (NTTaskReader read: '- [x](https://pharo.org) site
- [ ] [x](https://pharo.org) site') items.
	self deny: items first isDone.
	self assert: items first title equals: '[x](https://pharo.org) site'.
	self deny: items second isDone.
	self assert: items second title equals: '[x](https://pharo.org) site'
]

{ #category : 'tests - free text' }
NTTaskReaderTest >> testOtherLinesAreFreeText [

	| task |
	task := NTTaskReader read: '### Compleshion
Some context.
* not an item
#jot
- pass on server'.
	self assert: task title equals: ''.
	self assert: task items size equals: 1.
	self assert: task items first textBefore equals: '### Compleshion
Some context.
* not an item
#jot
' withUnixLineEndings
]

{ #category : 'tests' }
NTTaskReaderTest >> testParseErrorReportsLine [

	| error |
	error := [
		         NTTaskReader read: (self text: '- [ ] a
- [ ] b @due(2026
') ]
		         on: NTTaskParseError
		         do: [ :e | e ].
	self assert: error lineNumber equals: 2.
	self assert: error line equals: '- [ ] b @due(2026'
]

{ #category : 'tests - free text' }
NTTaskReaderTest >> testPlainBulletIsAnOpenItem [

	| task |
	task := NTTaskReader read: '- pass on server
- sketch the paper @due(2026-11-20) #jot'.
	self assert: task items size equals: 2.
	self deny: task items first isDone.
	self assert: task items first title equals: 'pass on server'.
	self assert: task items second due equals: (Date year: 2026 month: 11 day: 20).
	self assert: (task items second tags includes: 'jot')
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadCrLineEndings [

	| task |
	task := NTTaskReader read: (String crlf join: #( '- [ ] a' '- [ ] b' '' )).
	self assert: task items size equals: 2
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadDescription [

	| task |
	task := NTTaskReader read: (self text: '- [ ] Write release notes
  Mention the new compiler.
  Link the changelog.
- [ ] Sign-off
').
	self assert: task items size equals: 2.
	self assert: task items first description equals: (String cr join: #( 'Mention the new compiler.' 'Link the changelog.' )).
	self assert: task items second description isEmpty
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadDoneItem [

	| item |
	item := NTTaskReader new readItemLine: '- [x] Call Bob'.
	self assert: item isDone
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadDoneItemWithUppercaseX [

	| item |
	item := NTTaskReader new readItemLine: '- [X] Call Bob'.
	self assert: item isDone
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadEmptyText [

	| task |
	task := NTTaskReader read: ''.
	self assert: task items isEmpty.
	self assert: task isOpen
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadFileWithoutMetadata [

	| task |
	task := NTTaskReader read: (self text: '- [ ] Call Bob
').
	self assert: task title isEmpty.
	self assert: task items size equals: 1
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadFinishedDate [

	| task |
	task := NTTaskReader read: (self text: '{
  "title" : "Move office",
  "status" : "finished",
  "finishedDate" : "2026-10-21"
}

- [x] Pack books
').
	self assert: task isFinished.
	self assert: task finishedDate equals: (Date year: 2026 month: 10 day: 21)
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadKeepsItemOrder [

	| task |
	task := NTTaskReader read: (self text: '- [ ] c
- [x] a
- [ ] b
').
	self assert: (task items collect: [ :each | each title ] as: Array) equals: #( 'c' 'a' 'b' )
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadKeyValueWithSpaces [

	| item |
	item := NTTaskReader new readItemLine: '- [ ] Sign-off @waitingOthers(Marcus Denker)'.
	self assert: item waitingOthers equals: 'Marcus Denker'
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadKeysAndTagsInOrder [

	| item |
	item := NTTaskReader new readItemLine: '- [ ] Write release notes @due(2026-11-15) #release @prio(high)'.
	self assert: item title equals: 'Write release notes'.
	self assert: (item annotations collect: [ :each | each name ] as: Array) equals: #( 'due' 'release' 'prio' ).
	self assert: item due equals: (self nov: 15).
	self assert: (item hasTag: 'release').
	self assert: item isHighPriority
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadMetadata [

	| task |
	task := NTTaskReader read: (self text: '{
  "title" : "Pharo 14 release",
  "project" : "Pharo",
  "status" : "open",
  "creationDate" : "2026-11-04T10:00:00+01:00",
  "lastModificationDate" : "2026-11-09T18:20:00+01:00"
}
').
	self assert: task title equals: 'Pharo 14 release'.
	self assert: task project equals: 'Pharo'.
	self assert: task isOpen.
	self assert: task creationDate equals: (DateAndTime fromString: '2026-11-04T10:00:00+01:00').
	self assert: task lastModificationDate equals: (DateAndTime fromString: '2026-11-09T18:20:00+01:00')
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadOpenItem [

	| item |
	item := NTTaskReader new readItemLine: '- [ ] Call Bob'.
	self deny: item isDone.
	self assert: item title equals: 'Call Bob'
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadUrlKey [

	| item |
	item := NTTaskReader new readItemLine: '- [ ] Read doc @url(https://pharo.org/a#b)'.
	self assert: item url equals: 'https://pharo.org/a#b'.
	self assert: item tags isEmpty
]

{ #category : 'tests' }
NTTaskReaderTest >> testReadValuelessKey [

	| item |
	item := NTTaskReader new readItemLine: '- [ ] Get contract @waitingOthers'.
	self assert: item title equals: 'Get contract'.
	self assert: item isWaitingOthers.
	self assert: item waitingOthers isNil
]

{ #category : 'tests - sloppy checkboxes' }
NTTaskReaderTest >> testSloppyDoneCheckboxes [
	"One ticked box is enough"

	#( '- [x][] Call Bob' '- [][x] Call Bob' '- [ x ] Call Bob' '-[X]Call Bob' ) do: [ :line |
		self assert: (NTTaskWriter new itemLine: (NTTaskReader read: line) items first) equals: '- [x] Call Bob' ]
]

{ #category : 'tests - sloppy checkboxes' }
NTTaskReaderTest >> testSloppyOpenCheckboxes [
	"However the box is typed, the line is written back as a clean checkbox"

	#( '- [][] Call Bob' '- [ ][ ] Call Bob' '- [] [ ] Call Bob' '- []Call Bob' '-[] Call Bob' '-[ ]Call Bob' '- [  ] Call Bob'
	   '-  [ ]  Call Bob' ) do: [ :line |
		self assert: (NTTaskWriter new itemLine: (NTTaskReader read: line) items first) equals: '- [ ] Call Bob' ]
]

{ #category : 'tests' }
NTTaskReaderTest >> testStaleFinishedStatusIsCorrectedByItems [

	| task |
	task := NTTaskReader read: (self text: '{
  "title" : "Move office",
  "status" : "finished",
  "finishedDate" : "2026-10-21"
}

- [x] Pack books
- [ ] Clean old office
').
	self assert: task isOpen.
	self assert: task finishedDate isNil
]

{ #category : 'tests' }
NTTaskReaderTest >> testStaleOpenStatusBecomesFinished [

	| task |
	task := NTTaskReader read: (self text: '{
  "title" : "Move office",
  "status" : "open"
}

- [x] Pack books @done(2026-10-21)
').
	self assert: task isFinished.
	self assert: task finishedDate equals: (Date year: 2026 month: 10 day: 21)
]

{ #category : 'tests - sloppy checkboxes' }
NTTaskReaderTest >> testTitleStart [

	self assert: (NTTaskReader new titleStartIn: '- [ ] Call') equals: 7.
	self assert: (NTTaskReader new titleStartIn: '-[][x]Call') equals: 7.
	self assert: (NTTaskReader new titleStartIn: '- Call') equals: 3.
	self assert: (NTTaskReader new titleStartIn: 'Free text') equals: 1
]

{ #category : 'tests - free text' }
NTTaskReaderTest >> testUnclosedKeyRaisesError [

	self
		should: [
				NTTaskReader read: (self text: '- [ ] a
- [ ] b @due(2026
') ]
		raise: NTTaskParseError
]

{ #category : 'tests - errors' }
NTTaskReaderTest >> testUnclosedKeyValueRaisesError [

	self should: [ NTTaskReader new readItemLine: '- [ ] Send @due(2026-11-15' ] raise: NTTaskParseError
]

{ #category : 'tests - errors' }
NTTaskReaderTest >> testUnclosedMetadataRaisesError [

	self
		should: [
				NTTaskReader read: (self text: '{
  "title" : "x"
') ]
		raise: NTTaskParseError
]

{ #category : 'tests' }
NTTaskReaderTest >> testUnknownMetadataIsKept [

	| task |
	task := NTTaskReader read: (self text: '{
  "title" : "Pharo 14 release",
  "owner" : "Stef"
}
').
	self assert: (task otherMetadata at: 'owner') equals: 'Stef'
]

{ #category : 'tests - errors' }
NTTaskReaderTest >> testUnknownStatusRaisesError [

	self
		should: [
				NTTaskReader read: (self text: '{
  "status" : "sleeping"
}
') ]
		raise: NTTaskParseError
]

{ #category : 'tests' }
NTTaskReaderTest >> testWordsAfterAnnotationsGoToTitle [

	| item |
	item := NTTaskReader new readItemLine: '- [ ] Send @due(2026-11-15) the slides'.
	self assert: item title equals: 'Send the slides'.
	self assert: item due equals: (self nov: 15)
]
