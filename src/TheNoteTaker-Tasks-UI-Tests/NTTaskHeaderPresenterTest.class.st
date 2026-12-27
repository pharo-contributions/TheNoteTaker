"
I test `NTTaskHeaderPresenter` on its own. What it does with the editor (saving, id, completion on the projects of the repository) is covered by `NTTaskEditorPresenterTest`.
"
Class {
	#name : 'NTTaskHeaderPresenterTest',
	#superclass : 'NTTaskUITestCase',
	#category : 'TheNoteTaker-Tasks-UI-Tests',
	#package : 'TheNoteTaker-Tasks-UI-Tests'
}

{ #category : 'tests' }
NTTaskHeaderPresenterTest >> headerOn: aTask [

	^ NTTaskHeaderPresenter newApplication: application model: aTask
]

{ #category : 'tests' }
NTTaskHeaderPresenterTest >> testChangedNameIsAnnounced [

	| task header changes |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	header := self headerOn: task.
	changes := 0.
	header whenTaskChangedDo: [ changes := changes + 1 ].
	header titleInput text: 'Fix the CI'.
	header applyTitle.
	self assert: task title equals: 'Fix the CI'.
	self assert: changes equals: 1
]

{ #category : 'tests' }
NTTaskHeaderPresenterTest >> testTakingTheTypedFieldsAnnouncesNothing [

	| task header changes |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	header := self headerOn: task.
	changes := 0.
	header whenTaskChangedDo: [ changes := changes + 1 ].
	header projectInput text: 'Admin'.
	self assert: header takeTypedFields.
	self assert: task project equals: 'Admin'.
	self assert: changes equals: 0
]

{ #category : 'tests' }
NTTaskHeaderPresenterTest >> testUnchangedNameIsNotAnnounced [

	| header changes |
	header := self headerOn: (self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' )).
	changes := 0.
	header whenTaskChangedDo: [ changes := changes + 1 ].
	header applyTitle.
	self assert: changes equals: 0
]
