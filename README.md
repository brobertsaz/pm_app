# Wobble

Trello-style boards, plus a Today page that gathers due cards from every board.
Ruby on Rails 8.1 (Ruby 4.0.6), Vue 3.5, PostgreSQL.

- **Today** (`/`): unfinished cards and checklist steps with a due date. Ticking one moves it to its board's list for finished cards.
- **Calendar**: the same across a month, finished ones included. Drag to change a date.
- **Boards**: filter, sort, fold, or move a whole list of cards at once. Lists can be added, renamed, reordered and archived. Each board has one list marked for finished cards.
- **Cards**: description, due date, repeats, labels, checklist, files, comments, and the cards it is waiting on. Drag to reorder or move between lists.
- **Archive**: cards and lists are archived first, and can only be deleted for good from there.
- **Search**: titles, descriptions, comments, checklists and file names, archive included.
- **Trello import** (Boards, Import from Trello): a board's JSON export, then its files and older comments with a Trello key.
- **Download** (Board settings): everything on a board as a zip.

Each board has one owner, who can invite people with a link that lasts a week. Anyone on the board can change its cards; only the owner can invite, remove people or delete it. Other people's changes show when you come back to the tab or reload.

Everyone else can only join a waitlist. To let people make accounts, start the server with `OPEN_SIGNUPS=1`.

## Setup

Needs Ruby 4.0.6, Node 22+ and PostgreSQL.

```bash
bundle install
npm install
bin/rails db:prepare
npm run build && npm run build:css
bin/rails server
```

`Procfile.dev` runs the server and both asset watchers (use any Procfile runner).
In development, `db:seed` adds demo boards: sign in as `demo@example.com` / `demo-password`.

## Tests

```bash
bundle exec rspec
```
