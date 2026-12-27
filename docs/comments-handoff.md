# Comments on writing entries: handoff

Written 2026-12-25. Next task: **add comments**.

## Goal

Comments on a changing text, to start conversations that shape it: picture a group of
editors working with an author. The author takes part in the threads, revises, and
(later) points from a change back to the discussions it answers.

The user selects text on an entry, it is highlighted, and an icon appears showing that
a comment can be added to that selection.

## Current state (versioning is done)

Branch `comments-v2`; everything is committed in `12097c2`. 47 specs pass
(`bundle exec rspec`). The screens have had little or no manual checking by Claude.

- Rails app with HAML, Tailwind, importmap, Action Text/Trix. Run with `bin/dev`.
- `WritingEntry` (formerly Submission), `has_rich_text :content`. Entries are only
  visible to their owner (`current_account.writing_entries`).
- `EntryVersion`: `writing_entry_id`, `number`, `title`, `note`, `created_at`, rich
  text `content`. Unique on entry and number; updates raise `ReadOnlyRecord`.
- `WritingEntry#latest_version`, `#version_state` (`never`, `changed`, `matches`),
  `#check_in!(note:)` (does nothing if nothing changed).
- Check in from the editor saves first (`WritingEntriesController#update` with
  `params[:check_in]`); from the show page it posts to `EntryVersionsController#create`.
- Show page displays the latest version when there are uncommitted changes, with a
  "View current text" link (`?current=1`).
- Older versions: `/writing_entries/:writing_entry_id/versions/:number`, view only.
- Status labels: "Not checked in yet", "Unsaved changes" (typing), "Uncommitted
  draft" (saved, differs from latest version), "vN" (matches latest).
- Editor is a document-style sheet shared by new and edit (`_form.html.haml`).
  Cmd-S / Ctrl-S saves.

## Decisions so far

- Comments go only on the **latest checked-in version**. Older versions and their
  comments can be viewed, but not commented on.
- Comments can be made **only on the show page**. A draft being edited can't be
  commented on, so the edit page gets no commenting. That includes the show page's
  "View current text" (`?current=1`) view when it shows an uncommitted draft.
- The first version does **not carry threads over** to new versions. A thread stays on
  the version where it started.
- **Anyone who can get to an entry can comment on it**, however they got access. Tie
  commenting to access, not ownership. Today only the owner can open an entry.
- Linking threads to the changes that answer them is **postponed**.
- Live comparison of editor text with saved versions was rejected as too fancy for now.
- The old Draft/Published status is going away; the user will rework that. Don't build
  on it.

## Proposed design for comments (not yet confirmed in detail)

The user liked the basic schema:

| Piece | Holds |
|---|---|
| Thread | One conversation |
| Comment | A message in a thread (editor or author) |
| Anchor | Where the thread sits in a version: quote, prefix, suffix, start offset |

- Anchor: the selected text, about 32 characters either side, and the character offset
  as a hint. Prefix and suffix alone are too fragile.
- Match on text with whitespace normalized: Trix and the show page structure line
  breaks differently.
- Highlight with the CSS Custom Highlight API, so highlights are never saved into the
  content.
- Re-finding anchors in newer versions (exact quote, then context, then approximate,
  else "original text changed") is only needed once threads carry forward, so it is
  not part of the first version.
- Threads have no status and can't be resolved: comments are a permanent part of the document.
- Comments attach to the body, not the title (assumption).

## Working preferences

- Don't run or screenshot the app to verify changes; the user checks in the browser.
  Show it in a browser only when asked. Running specs has been fine.
- For design questions, give a recommendation and discuss before building.
- The user commits to git themselves.
- Keep diffs limited to the task: no lint autocorrect on whole folders.
