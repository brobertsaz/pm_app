# PM App

A project management app: Ruby on Rails 8.1 (Ruby 4.0.6), Vue 3.5, Vuetify 3, PostgreSQL.

## What works in the UI

- Sign up and sign in
- Projects: create, edit, delete, with status, priority and due date
- Task board with drag and drop and live updates
- Comments and file attachments on projects
- Dashboard, calendar, search, analytics
- Project templates, CSV/PDF export, dark mode

## API only (no screens yet)

Time entries, tags, project members, and comments and files on tasks.

## Known limits

- Only a project's owner can see it. Adding a member records them (and emails them) but grants no access.
- There is no automated test suite.
- Vuetify is on 3.x; 4.x is a breaking upgrade that has not been done.

## Setup

Needs Ruby 4.0.6, Node 22+, PostgreSQL, and Redis (for Sidekiq and for production Action Cable).

```bash
bundle install
npm install
bin/rails db:prepare
npm run build && npm run build:css
bin/rails server
```

`Procfile.dev` runs the server and both asset watchers (use any Procfile runner).

In development, emails open in your browser (letter_opener). On a machine without one, set `LAUNCHY_DRY_RUN=true`.

The daily deadline reminders need `bundle exec sidekiq`.
