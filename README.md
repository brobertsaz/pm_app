# Wobble

Trello-style boards you run yourself, with cards that move like jello and one page for what's due today.

![A Wobble board with three lists of cards](docs/board.png)

## Who made this

**Claude wrote the code. Bob Roberts directed all of it.**

This isn't agent-assisted coding, where a person writes the program and a tool fills in the gaps. Claude, Anthropic's AI model, built it: the app, the design, the tests and this README. Bob decided what it does, how it looks and feels, what stayed, what got thrown out, and when it was good enough.

## Install

You need [Docker](https://docs.docker.com/get-docker/) and Git. The first install takes a few minutes, and there's jello to watch.

```bash
git clone https://github.com/brobertsaz/pm_app.git wobble
cd wobble
./install
```

It opens in your browser, where you make the first account. After that, people can only join through an invite.

### For a team, on a server

Put it on a server your team can reach. Point a domain at the server, open ports 80 and 443, then:

```bash
./install boards.example.com
```

HTTPS is set up and renewed for you. Make the first account right away: until someone does, anyone who finds the address can.

### Other ways to run it

- **On your home or office network, without a domain:** add `BIND=0.0.0.0` to `.env` and run `./install` again. This is plain HTTP, so only do it on a network you trust.
- **Windows:** use WSL, or run `docker compose up --detach --build` and open <http://localhost:3000>.
- **A host that runs Dockerfiles:** give it a PostgreSQL `DATABASE_URL`, a `SECRET_KEY_BASE`, and a disk mounted at `/app/storage` that user `app` can write to.

### Update

```bash
git pull
./install
```

Boards, files and accounts stay.

### Back up

Everything is in the database and one folder of files. Take both:

```bash
docker compose exec -T db pg_dump -U wobble --clean --if-exists wobble > wobble.sql
docker compose cp app:/app/storage ./wobble-files
```

To put them back on a fresh install:

```bash
docker compose exec -T db psql -q -U wobble wobble < wobble.sql
docker compose cp ./wobble-files/. app:/app/storage
docker compose exec -u root app chown -R app:app /app/storage
docker compose restart app
```

### Someone forgot their password

Wobble doesn't send email yet, so set a new one for them:

```bash
docker compose exec app bin/rails runner 'User.find_by!(email: "them@example.com").update!(password: "a new password")'
```

### Stop it

`docker compose --profile https down` stops it and keeps your boards. Adding `--volumes` deletes them for good.

## What it does

- **Boards**: coloured lists you can add, rename, reorder, fold, sort and archive. Filter cards by words, label, person or date.
- **Cards**: description, due date, repeats, labels, people, checklist, comments, files up to 25 MB, and the cards it is waiting on.
- **Today**: everything unfinished with a due date, from every board. Tick it off there.
- **Calendar**: the same across a month. Drag to change a date.
- **Live updates**: changes show up for everyone looking at the board. They wait while you're dragging, and never replace what you're typing.
- **Search**: titles, descriptions, comments, checklists and file names, archive included.
- **Trello import**: see below.
- **Download**: everything on a board, files included, as a zip.

Each board has one owner, who invites people with a link that lasts a week. Anyone on the board can change its cards. Only the owner can invite, remove people or delete the board.

Not built yet: email, notifications, phone apps and view-only access.

## Bring a board from Trello

1. In Trello, open the board's menu and export it as JSON.
2. In Wobble, go to **Boards**, choose **Import from Trello** and pick that file.
3. Trello leaves uploaded files and older comments out of the export. To bring those too, choose **Files from Trello** on the new board and give it a Trello key and token. They are only held in memory while it runs.

## Work on it

Ruby on Rails 8.1, Vue 3.5 and PostgreSQL. You need Ruby 4.0.6, Node 22 or newer, and PostgreSQL running.

```bash
bundle install
npm install
bin/rails db:prepare
npm run build && npm run build:css
bin/rails server
```

Then open <http://localhost:3000/users/sign_in> and sign in to the demo boards as `demo@example.com` / `demo-password`. (`bin/rails db:seed` adds them if they're missing.) `Procfile.dev` runs the server and rebuilds the JavaScript and CSS as you edit.

```bash
bundle exec rspec
```

| Where | What |
| --- | --- |
| `app/models` | The rules: ordering, repeats, archive, import and export |
| `app/javascript/components` | The screens, in Vue |
| `app/javascript/lib/motion.js` | The wobble |
| `app/channels`, `app/javascript/lib/live.js` | Live updates, carried by PostgreSQL, so there's no Redis to run |
| `install`, `compose.yml`, `Dockerfile` | The install |

In development the front page is the public landing page with its waitlist; an install goes straight to setup or sign-in. `OPEN_SIGNUPS=1` lets anyone make an account.

## Licence

[GNU AGPL, version 3](LICENSE). Use it, change it and run it for your team for free. If you let other people use a changed version, even just over the internet, you have to offer them its source under the same licence.

Wobble isn't made or endorsed by Trello or Atlassian.
