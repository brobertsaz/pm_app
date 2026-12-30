# PM App

Trello-style boards, plus a Today page that gathers due cards from every board.
Ruby on Rails 8.1 (Ruby 4.0.6), Vue 3.5, PostgreSQL.

- **Today** (`/`): unfinished cards with a due date. Ticking one moves it to its board's list for finished cards.
- **Boards**: lists you can add, rename, reorder and archive. Each board has one list marked for finished cards.
- **Cards**: description, due date, labels, checklist, files and comments. Drag to reorder or move between lists.
- **Archive**: cards and lists are archived first, and can only be deleted for good from there.

Each board belongs to one user. There is no sharing yet.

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
