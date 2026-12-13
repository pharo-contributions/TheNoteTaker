"
I am a row of a website: an address, without label (`website`, a String). See `NTContactRowPresenter`.

## Examples

```
NTWebsiteRowPresenter instanceWebsite
```
"
Class {
	#name : 'NTWebsiteRowPresenter',
	#superclass : 'NTContactRowPresenter',
	#instVars : [
		'valueInput'
	],
	#category : 'TheNoteTaker-Contacts-UI',
	#package : 'TheNoteTaker-Contacts-UI'
}

{ #category : 'instances' }
NTWebsiteRowPresenter class >> instanceWebsite [

	<sampleInstance>
	^ self new
		  website: 'https://pharo.org';
		  yourself
]

{ #category : 'layout' }
NTWebsiteRowPresenter >> defaultLayout [
	"A website has no label"

	^ SpBoxLayout newLeftToRight
		  spacing: 4;
		  add: valueInput;
		  add: removeButton width: 28;
		  yourself
]

{ #category : 'initialization' }
NTWebsiteRowPresenter >> initializeInputs [

	valueInput := self newTextInput
		              placeholder: 'https://…';
		              yourself
]

{ #category : 'accessing' }
NTWebsiteRowPresenter >> inputs [

	^ { valueInput }
]

{ #category : 'accessing' }
NTWebsiteRowPresenter >> valueInput [

	^ valueInput
]

{ #category : 'accessing' }
NTWebsiteRowPresenter >> website [

	^ valueInput text asString trimBoth
]

{ #category : 'accessing' }
NTWebsiteRowPresenter >> website: aString [

	valueInput text: aString
]
