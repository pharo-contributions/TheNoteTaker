"
I am a link to a task list, `@task(id)`: id is the id of the task list (`NTTask>>#id`). Opening me shows the task list. See `NTLink`.

## Examples

```
NTTaskLink instanceRelease
```
"
Class {
	#name : 'NTTaskLink',
	#superclass : 'NTLink',
	#category : 'TheNoteTaker',
	#package : 'TheNoteTaker'
}

{ #category : 'completion' }
NTTaskLink class >> chooserIn: anEditor [

	^ anEditor newTaskLinkChooser
]

{ #category : 'ui' }
NTTaskLink class >> chooserTitle [
	"The title of the dialog that chooses what I link to"

	^ 'Link to task list'
]

{ #category : 'instances' }
NTTaskLink class >> instanceRelease [

	<sampleInstance>
	^ (self allIn: 'Prepare @task(release)') first
]

{ #category : 'accessing' }
NTTaskLink class >> prefix [

	^ '@task('
]

{ #category : 'opening' }
NTTaskLink class >> repositoryIn: anEditor [

	^ anEditor tasksRepository
]

{ #category : 'printing' }
NTTaskLink >> helpFor: aTaskOrNil [

	^ (aTaskOrNil
		   ifNil: [ 'No task list with id {1}' ]
		   ifNotNil: [ 'Task list {1} (Cmd+click to open)' ]) format: { id }
]

{ #category : 'opening' }
NTTaskLink >> openIn: anEditor [

	^ anEditor openTaskLink: self
]

{ #category : 'opening' }
NTTaskLink >> targetIn: anEditor [

	^ anEditor taskWithId: id
]
