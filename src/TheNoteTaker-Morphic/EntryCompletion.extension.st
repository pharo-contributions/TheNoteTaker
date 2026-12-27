Extension { #name : 'EntryCompletion' }

{ #category : '*TheNoteTaker-Morphic' }
EntryCompletion >> fitChooserNextTo: aFieldMorph [
	"Keep the open chooser in the usable area: when its choices do not fit below the field, show them above it if there is more room there, shortened if needed, or else shorten them below it.
	The chooser may already be closed, by a change of focus while it opened: there is nothing to fit then.
	TheNoteTaker extension until Pharo includes pharo-project/pharo#20517 (Pharo 14) and #20518 (Pharo 15)"

	| area fieldBounds roomBelow roomAbove |
	chooser ifNil: [ ^ self ].
	area := chooser allowedArea.
	chooser bottom > area bottom ifFalse: [ ^ self ].
	fieldBounds := aFieldMorph boundsInWorld.
	roomBelow := area bottom - fieldBounds bottom - 2.
	roomAbove := fieldBounds top - area top - 2.
	roomAbove > roomBelow ifFalse: [ ^ chooser forcesHeight: roomBelow ].
	chooser height > roomAbove ifTrue: [ chooser forcesHeight: roomAbove ].
	chooser position: chooser left @ (fieldBounds top - chooser height)
]

{ #category : '*TheNoteTaker-Morphic' }
EntryCompletion >> openChooserWith: aToken from: aFieldMorph [
	"TheNoteTaker override until Pharo includes pharo-project/pharo#20517 (Pharo 14) and #20518 (Pharo 15):
	open the chooser before fitting it in the usable area"

	self closeChooser.
	self chooserWith: aToken.
	chooser ifNotNil: [
		| baseColor |
		baseColor := aFieldMorph window
			             ifNil: [ aFieldMorph color veryMuchLighter ]
			             ifNotNil: [ :w | w paneColor veryMuchLighter ].
		chooser baseColor: baseColor.
		chooser oneMenuOfWidth:
			aFieldMorph bounds width - aFieldMorph layoutInset
			- (aFieldMorph borderWidth * 2) - 2.
		chooser fillStyle:
			(aFieldMorph theme textEditorNormalFillStyleFor: aFieldMorph).
		chooser requestor: aFieldMorph.
		chooser position:
			aFieldMorph bottomLeft + (aFieldMorph borderWidth @ 0).
		chooser open.
		self fitChooserNextTo: aFieldMorph ].
	^ chooser
]
