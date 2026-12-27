Extension { #name : 'SpTextInputFieldPresenter' }

{ #category : '*TheNoteTaker-Spec' }
SpTextInputFieldPresenter >> completion: aTextCompletion [
	"Propose the items of aTextCompletion while the user types. Unlike entryCompletion:, it does not depend on the backend"

	self withAdapterDo: [ :anAdapter | anAdapter completeWith: aTextCompletion ].
	self whenBuiltDo: [ self withAdapterDo: [ :anAdapter | anAdapter completeWith: aTextCompletion ] ]
]
