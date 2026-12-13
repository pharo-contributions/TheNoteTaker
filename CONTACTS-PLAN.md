# Contacts in TheNoteTaker: plan

Agreed on 2026-12-13.

## Scope

A full address book, owned by TheNoteTaker in its own format. vCard is used only to import and export contacts,
through a vCard reader and writer.

## Storage

- One file per contact, `contacts/<name>.contact.md`, in the notes folder.
- A JSON block (written with `STONJSON`, as the task lists) holds the fields; free Markdown notes follow it.

## Fields

- Given name and family name; the display name is computed from them, or set when it differs.
- Organisation and job title.
- Emails, phones and postal addresses: several of each, each with a label.
  Email labels: work, home, other. Phone labels: mobile, work, home, other.
  An address has a street, a postal code, a city and a country.
- Websites, several.
- Birthday.
- Free notes: the Markdown text below the fields.
- Unknown fields (for example from a vCard import) are kept in the file and shown read-only in "Other fields".

## Ids and links

- Each contact has an id, filled in from its name in lowercase with hyphens (`marcus-denker`), unique, and changeable
  with a "…" button, as the task lists.
- Notes link to a contact with `@contact(marcus-denker)`. Typing `@contact(` offers the contacts; the link is
  underlined, and Cmd+click opens the contact.
- In task lists and their items, `@contact(id)` can appear anywhere, and `@waitingOthers(id)` is a link when the id
  is a contact (otherwise, as `@waitingOthers(Marcus)` today, it stays plain text). No existing file is rewritten.
- A contact does not list where it is mentioned.
- Broken links: links are left as they are; a link to a missing contact is shown differently ("No contact with id
  …"), and Cmd+click on it offers to create that contact. Changing an id or deleting a contact asks nothing.

## User interface

- A third pane, Contacts, beside the notes and the tasks.
  - Left: a "New contact…" field (Enter creates the contact: creating happens only there), the list of contacts and
    a search.
  - Right: the selected contact, or a hint when none is selected.
- Editing is a form only. Emails, phones, addresses and websites are rows with a label menu, a value and a remove
  button, and "Add …" buttons. A change is saved when its field is left or Enter is pressed: no Save button.
- Switching panes: three small icon buttons at the top left (notes, tasks, contacts), the current one highlighted,
  and Cmd+1, Cmd+2, Cmd+3.

## vCard import and export

- Import: choose one or more `.vcf` files. New people are added; people already there (same id, or a shared email)
  are skipped. At the end: "Imported N contacts, skipped M already present".
- Export: all contacts, or the selected one, to one `.vcf` file.
- Writes vCard 3.0; reads vCard 3.0 and 4.0. Fields without vCard equivalent are written as `X-` fields, so they
  come back on import; the free notes go to `NOTE`.

## Order

Each step is usable, tested and committed before the next one.

1. Model and files: the contact, the `contacts/` folder of the notes folder, reading and writing `.contact.md`
   files, ids filled in from the name and kept unique (`TheNoteTaker-Contacts`, `TheNoteTaker-Contacts-Tests`).
2. The Contacts pane: "New contact…" field, list and search, the form saved field by field, the read-only "Other
   fields" (`TheNoteTaker-Contacts-UI`), and the switch from the note taker.
3. Links: `@contact(id)` in notes (completion, underline, Cmd+click, missing contacts shown differently and created
   on Cmd+click), and in task lists and items (`@contact(id)`, `@waitingOthers(id)`). The code of the `@task(id)`
   links is generalised and shared, not copied.
4. vCard: a 3.0/4.0 reader and a 3.0 writer in their own package (`TheNoteTaker-VCard`), then Import… and Export… in
   the Contacts pane.
