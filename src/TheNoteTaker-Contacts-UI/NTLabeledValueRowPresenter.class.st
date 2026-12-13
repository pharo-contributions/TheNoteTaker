"
I am a row of an email or a phone number: its label and its value (`labeledValue`, an `NTLabeledValue`). See `NTContactRowPresenter`.

## Examples

```
NTLabeledValueRowPresenter instanceWorkEmail
```
"
Class {
	#name : 'NTLabeledValueRowPresenter',
	#superclass : 'NTContactRowPresenter',
	#instVars : [
		'valueInput'
	],
	#category : 'TheNoteTaker-Contacts-UI',
	#package : 'TheNoteTaker-Contacts-UI'
}

{ #category : 'instances' }
NTLabeledValueRowPresenter class >> instanceWorkEmail [

	<sampleInstance>
	^ self new
		  labels: NTContactEditorPresenter emailLabels;
		  labeledValue: NTLabeledValue instanceWorkEmail;
		  yourself
]

{ #category : 'initialization' }
NTLabeledValueRowPresenter >> initializeInputs [

	valueInput := self newTextInput
]

{ #category : 'accessing' }
NTLabeledValueRowPresenter >> inputs [

	^ { valueInput }
]

{ #category : 'accessing' }
NTLabeledValueRowPresenter >> labeledValue [

	^ NTLabeledValue label: self label value: valueInput text asString trimBoth
]

{ #category : 'accessing' }
NTLabeledValueRowPresenter >> labeledValue: aLabeledValue [

	self label: aLabeledValue label.
	valueInput text: aLabeledValue value
]

{ #category : 'accessing' }
NTLabeledValueRowPresenter >> valueInput [

	^ valueInput
]
