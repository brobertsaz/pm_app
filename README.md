# Wobble

Trello-style boards you run yourself, with cards that move like jello and one page for what's due today.

[![Security](https://github.com/brobertsaz/wobble/actions/workflows/security.yml/badge.svg?branch=master)](https://github.com/brobertsaz/wobble/actions/workflows/security.yml?query=branch%3Amaster) [![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/brobertsaz/wobble/badge)](https://scorecard.dev/viewer/?uri=github.com/brobertsaz/wobble)

**[What it does](#what-it-does)** · **[Install](#install)** · **[Set it up](#next-steps)** · **[Look after it](#look-after-it)** · **[Work on it](#work-on-it)**

![Dragging a card, then a whole list, across a Wobble board. They bend as they move and jiggle when they land](docs/wobble.gif)

## Who made this

**Claude wrote the code. Bob Roberts directed all of it.**

This isn't agent-assisted coding, where a person writes the program and a tool fills in the gaps. Claude, Anthropic's AI model, built it: the app, the design, the tests and this README. Bob decided what it does, how it looks and feels, what stayed, what got thrown out, and when it was good enough.

## What it does

![A Wobble board with four lists of cards](docs/board.png)

### Boards and cards

- **Boards**: coloured lists you can add, rename, reorder, fold, sort and archive. Filter cards by words, label, person or date.

- **Cards**: description, due date, repeats, labels, people, checklist, comments, files up to 25 MB, optional points, and the cards it is waiting on. Type `@` in a comment to mention someone on the board.

- **Search**: titles, descriptions, comments, checklists and file names, archive included.

- **Live updates**: changes show up for everyone looking at the board. They wait while you're dragging, and never replace what you're typing.

- **Themes**: light, dark or matching your computer, plain or in five jello flavours.

### Knowing what's next

- **Today**: everything unfinished with a due date, from every board. Tick it off there.

- **Calendar**: the same across a month. Drag to change a date.

- **Progress**: [when a board will be finished](#see-when-a-board-will-be-finished), and what added work does to that date.

- **Notifications**: optional, by email, text or Slack. Hear when you're put on a card, when someone mentions you or comments on your card, and each morning what's due.

### Working with other tools

- **Slack**: optional. New cards on a board can [go to a channel](#turn-on-slack).

- **AI tools**: Claude Code, Cursor and others can [read your boards](#connect-an-ai-tool).

- **Trello import**: [lists, cards, labels, checklists and more](#bring-a-board-from-trello).

- **Download**: everything on a board, files included, as a zip.

### Who can do what

| Who | What they can do |
| --- | --- |
| **Anyone on a board** | Changes its cards |
| **The board's owner** | Also invites people by email or with a link that lasts a week, removes them, posts new cards to Slack, and deletes the board |
| **The first account** | Runs the server, in **Settings**: email, Slack and Twilio. Also sees which boards everyone is on, and can take someone off all the boards they were invited to |

Your name at the top opens a menu with **Account** (notifications, mobile number and AI tools) and **Sign out**.

### Not built yet

Phone apps and view-only access.

## What people wanted from Trello

Before adding most of this, we read what people complain about in Trello: Atlassian's forum and bug tracker, Hacker News, Trustpilot, app stores and the press, in December 2026. These came up again and again, and shaped what Wobble does.

| What people said about Trello | In Wobble |
| --- | --- |
| The 2025 redesign added clutter, and moved comments to a side column | One column per card, comments included. No inbox or planner panels |
| It's hard to see what's due across all your boards | **Today** and **Calendar** cover every board, checklist steps included |
| The calendar view costs extra | It's built in |
| Free workspaces stop at 10 boards and 10 people | No limit on either |
| Cards can't wait on other cards without an add-on | They can, and they show what they're waiting for |
| Repeating cards are awkward | Finish one and the next appears, with its new date |
| Search misses things | It covers comments, checklists, file names and the archive |
| Big boards get hard to read | Filter the board, and sort or fold its lists |
| Exports leave things out, and a spreadsheet needs a paid plan | One zip with everything: files, comments and a spreadsheet |
| Reports are thin | **Progress** estimates when a board will be finished, and shows what added work does to that date |

People also asked for things Wobble doesn't have: working offline, a phone app, and rules that move cards for you. We couldn't read Reddit, so its complaints aren't counted here.

Trello's limits and prices are from its own site in December 2026, and may have changed. Wobble isn't made by, or connected with, Trello or Atlassian.

## Install

Pick where it should live:

| Where | Good for |
| --- | --- |
| **[Your own computer](#on-your-own-computer)** | Just you, or trying it out |
| **[A server](#on-a-server-for-a-team)** | A team, from anywhere |
| **[Your home or office network](#on-your-home-or-office-network)** | People on the same Wi-Fi |
| **[Railway](#on-railway)** | A team, without looking after a server |
| **[A host that runs Dockerfiles](#on-a-host-that-runs-dockerfiles)** | Anywhere else |

### On your own computer

1. Install [Docker](https://docs.docker.com/get-docker/) and [Git](https://git-scm.com/downloads), and start Docker. On Windows, also [install WSL](https://learn.microsoft.com/windows/wsl/install) and do the next steps in its terminal.

2. Open a terminal and run:

   ```bash
   git clone https://github.com/brobertsaz/wobble.git
   cd wobble
   ./install
   ```

   The first time takes a few minutes, and there's jello to watch.

3. Wobble opens in your browser. If it doesn't, open the address the installer prints, usually <http://localhost:3000>.

4. Make the first account. It runs the server: only it can set up email, Slack and texts.

It starts again by itself whenever Docker does.

### On a server, for a team

You need a Linux server you can sign in to, and a domain or subdomain, like `boards.example.com`.

1. Where you manage the domain, add an **A record** that points it at the server's IP address.

2. Let ports **80** and **443** through the server's firewall.

3. Sign in to the server and install [Docker](https://docs.docker.com/engine/install/) and [Git](https://git-scm.com/downloads/linux).

4. Run this there, with your own domain:

   ```bash
   git clone https://github.com/brobertsaz/wobble.git
   cd wobble
   ./install boards.example.com
   ```

   HTTPS is set up and renewed for you. If the installer says you aren't allowed to use Docker, put `sudo` in front of `./install`, and of the `docker` commands below.

5. Open your domain and make the first account **right away**.

> [!IMPORTANT]
> Until someone makes the first account, anyone who finds the address can.

### On your home or office network

> [!WARNING]
> This is plain HTTP, so only do it on a network you trust.

1. Follow [the steps for your own computer](#on-your-own-computer), on a computer that stays on.

2. In the `wobble` folder, let others on the network in:

   ```bash
   echo "BIND=0.0.0.0" >> .env
   ./install
   ```

3. Find that computer's IP address in its network settings. Everyone opens `http://` + that address + `:3000`, like `http://192.168.1.20:3000`. Use that address yourself too, so the invite links you copy work for them.

### On Railway

[Railway](https://railway.com) builds Wobble from its Dockerfile, and takes care of the database and HTTPS. It charges for what you use.

1. [Fork this repository](https://github.com/brobertsaz/wobble/fork). Railway only updates by itself from a repository of your own.

2. In Railway, make a project with a **PostgreSQL** database. Then add your fork to it as a **GitHub Repo**. If it builds before you've finished the next steps, that first try fails, which is fine.

3. On the Wobble service, attach a **volume** at `/app/storage`. It holds people's files and the key to your saved passwords, so don't skip it.

4. In its **Settings**, generate a **domain**, and set the **healthcheck path** to `/up`.

   Check that **Branch connected to production** says `master` and that it auto deploys, or updates won't arrive. If it can't load your branches, give Railway access to your fork in [your GitHub app settings](https://github.com/settings/installations).

5. In its **Variables**, add these:

   ```
   DATABASE_URL=${{Postgres.DATABASE_URL}}
   DOMAIN=${{RAILWAY_PUBLIC_DOMAIN}}
   RAILWAY_RUN_UID=0
   ```

   The last one lets Wobble write to the volume.

6. Deploy, open the domain and make the first account **right away**.

> [!IMPORTANT]
> Until someone makes the first account, anyone who finds the address can.

#### Use your own domain

1. In the service's **Settings**, add a **custom domain**, like `boards.example.com`. Railway shows two records, a **CNAME** and a **TXT**.

2. Add both where you manage the domain. Many sites, like GoDaddy, add the domain to the name themselves. There, enter just `boards` and `_railway-verify.boards`.

3. Wait until the new address opens. It can take a few minutes, and shows a security warning until then.

4. In **Variables**, change `DOMAIN` to the new address, without `https://`. Links in emails, texts and Slack use it.

Everyone signs in again at the new address. Links to the Railway one still work. If you've connected AI tools, give them the new address.

Good to know:

- **Copies**: run one, not several.

- **Email**: needs Railway's Pro plan, because the others block mail servers.

- **Updates**: sync your fork on GitHub and Railway deploys it.

- **Backups**: turn on a schedule for both volumes, the database's and Wobble's. This also needs Pro.

The `docker` commands further down are for the other ways to install.

### On a host that runs Dockerfiles

Give it:

| What | Value |
| --- | --- |
| `DATABASE_URL` | A PostgreSQL database |
| `SECRET_KEY_BASE` | Any long random text that never changes |
| `DOMAIN` | Your domain |
| A disk at `/app/storage` | User `app` has to be able to write to it |

## Next steps

1. **Make a board.** Go to **Boards** and name one, or [bring one from Trello](#bring-a-board-from-trello).

2. **Turn on email** if you want notifications, password resets and invites by email. [Here's how](#turn-on-email).

3. **Invite people.** Open a board and choose **People**. Copy the link and send it yourself, or type an address if email is on. They make their own account from the link. It works for a week, and there's no other way to join.

4. **Turn on Slack or texts** if you want to hear about things there. Here's how for [Slack](#turn-on-slack) and [texts](#turn-on-texts).

5. **Choose what to hear about.** Everyone does this for themselves, under **Notify me** in **Account**.

## See when a board will be finished

Open a board and choose **Progress**. It charts finished work against all the work there is, and estimates a finish date from the pace of the last four weeks. A board needs two weeks of history first.

Set a **target date** and Wobble remembers what was on the board that day. From then on it lists what has been added, and how much later that makes the finish. Changing the date starts that count again.

It counts cards. To count points instead, turn on **Estimate cards in points** in **Board settings** and give each card a number. A card without one counts as an average card. Repeating cards are left out.

Cards that were finished before you updated Wobble, or imported from Trello, count as finished from the start, because nothing says when they were.

## Turn on email

Optional. It lets people reset a forgotten password, lets board owners email invites, and lets everyone choose what to be emailed about. Nobody gets notifications by email until they tick them under **Notify me** in **Account**.

### Get the details

Use **one** of these.

#### Gmail

This is easiest for a small team. It limits how many you can send a day.

1. Turn on [2-Step Verification](https://support.google.com/accounts/answer/185839) for the Google account.

2. [Make an app password](https://myaccount.google.com/apppasswords). Name it Wobble and copy the 16 characters Google shows you, without spaces.

If Google won't let you make one, it's probably a work or school account. Use a personal one or a sending service.

#### A sending service

This suits a team with its own domain. Make an account, verify your domain there, then find its SMTP details. [Resend](https://resend.com/docs/send-with-smtp), [Postmark](https://postmarkapp.com/developer/user-guide/send-email-with-smtp) and [Amazon SES](https://docs.aws.amazon.com/ses/latest/dg/smtp-credentials.html) all work. A new SES account only sends to addresses you've verified until Amazon approves it.

### Connect email

1. Open Wobble at the address everyone uses, not `localhost`. Without a domain, links in emails lead to the address you're on now.

2. Sign in with the first account and open **Settings**.

3. Under **Email**, fill in:

   | | Gmail | Resend | Postmark |
   | --- | --- | --- | --- |
   | Mail server | `smtp.gmail.com` | `smtp.resend.com` | `smtp.postmarkapp.com` |
   | Port | `587` | `587` | `587` |
   | Username | Your Gmail address | `resend` | Your server API token |
   | Password | The app password | Your API key | The same token again |
   | Send from | Your Gmail address | Any address on your domain | Any address on your domain |

4. Choose **Connect email**. Wobble sends you a test, and saves only if it goes through. Look in spam if you don't see it.

### If email isn't working

- **"Didn't accept that username and password"**: with Gmail, use the app password, not your usual one. Changing your Google password cancels it, so make a new one.

- **"Can't be reached"**: check the server name and port. Some hosts, DigitalOcean for one, block port 587. Use a sending service on another port: `2587` for Resend and Amazon SES, `2525` for Postmark.

## Turn on Slack

Optional, and one way: Wobble posts to Slack, and nothing comes back.

### Connect it

The first account does this once for the whole server.

1. Open **Settings**. Under **Slack**, choose **Make a Slack app**. It opens Slack with everything filled in: pick your workspace and choose **Create**.

2. In Slack, choose **Install to Workspace**. Then open **OAuth & Permissions** and copy the **Bot User OAuth Token**, which starts with `xoxb-`. It's the only token Wobble needs, so skip app-level tokens (`xapp-`), the client secret and the signing secret.

3. Paste it into **Settings** and choose **Connect Slack**. It then says **Connected to** and your workspace's name.

Nothing is posted yet. Choose what goes where next.

### Post new cards to a channel

Each board has its own channel, chosen by the board's owner.

1. Make the channel in Slack, or pick one you have. Wobble can't make it for you.

2. Open the board and choose **Board settings**. If it was open while you connected Slack, reload the page first.

3. Under **Slack**, type the channel's name, like `#projects`, and choose **Start posting**. Wobble posts a first message there, so you know it works.

For a **private channel**, first type `/invite @Wobble` in it. Then use the channel's ID instead of its name: it's at the bottom of the channel's details in Slack.

A new card shows up about a minute after you add it. Only new cards are posted, and everyone in the channel can read their titles, even people who aren't on the board. **Stop posting** in the same place turns it off.

### Get direct messages

Everyone chooses their own: open **Account** and tick **Slack** under **Notify me**. You don't get messages about your own comments.

### If Slack isn't working

- **No direct messages**: your Wobble account needs the same email address as your Slack account.

- **"Slack can't post there"**: check that the channel exists and is spelled the same. If it's private, invite the app and use the ID.

- **New cards stopped**: if the channel was archived, or the app was removed from it, Wobble forgets the channel. Choose one again in **Board settings**.

## Turn on texts

Optional. Texts go through your own Twilio account, which charges for each one.

1. Make an account at [twilio.com](https://www.twilio.com) and get a phone number.

2. To text people in the US, get the number approved first. Twilio requires it even for personal use: [register a local number](https://www.twilio.com/docs/messaging/compliance/a2p-10dlc) or [verify a toll-free one](https://www.twilio.com/docs/messaging/compliance/toll-free/console-onboarding).

3. Copy the **Account SID** and **Auth token** from the front page of the Twilio console.

4. Sign in to Wobble with the first account and open **Settings**. Under **Twilio**, enter both, put your Twilio number in **Send from**, and choose **Connect Twilio**.

5. Everyone who wants texts, you included, adds their own number in **Account**, confirms it with the code they get, and picks what to hear about under **Notify me**.

Texts link to the card when the server has a domain.

## Connect an AI tool

Claude Code, Cursor and other tools that speak [MCP](https://modelcontextprotocol.io) can read your boards: list them, open a board or a card, search, and see what's yours to do, or ask if a board is on track. They can't change anything.

1. In **Account**, under **AI tools**, name the tool and choose **Make a token**.

2. For Claude Code, paste the command it shows into a terminal. Other tools ask for the address and the token.

3. Ask something like "What's on my plate in Wobble?"

> [!WARNING]
> A token sees the boards you can see, so keep it private. **Remove** in Account stops it at once. A new password stops all of yours, so make new ones afterwards.

The tool has to be able to reach your Wobble: `localhost` only works on the same computer, and the claude.ai website and phone app can't connect yet.

## Bring a board from Trello

1. In Trello, open the board's menu, choose **Print, Export, and Share**, then export as JSON. Save the file.

2. In Wobble, go to **Boards**, choose **Import from Trello** and pick that file.

3. Trello leaves uploaded files and older comments out of the export. To bring those too, open the new board, choose **Files from Trello** and follow the steps there. It asks for a Trello key and token, which are only held in memory while it runs.

## Look after it

Run these in the `wobble` folder, on the computer or server it's installed on.

### Update

```bash
git pull
./install
```

Boards, files and accounts stay, and so does your domain.

### Back up

Everything is in the database and one folder of files. Take both:

```bash
docker compose exec -T db pg_dump -U wobble --clean --if-exists wobble > wobble.sql
docker compose cp app:/app/storage ./wobble-files
```

> [!IMPORTANT]
> Keep `wobble.sql` and `wobble-files` somewhere else, and private: they hold everyone's boards and the key to the email, Slack and Twilio passwords you saved.

### Restore

> [!WARNING]
> This replaces everything in the install you run it on.

[Install Wobble](#install) first if it's a new computer, and put `wobble.sql` and `wobble-files` in its `wobble` folder. Then:

```bash
docker compose exec -T db psql -q -o /dev/null -U wobble wobble < wobble.sql
docker compose cp ./wobble-files/. app:/app/storage
docker compose exec -u root app chown -R app:app /app/storage
docker compose restart app
```

### Someone forgot their password

With [email on](#turn-on-email), they choose **Forgot your password?** on the sign-in page. Without it, set a new one for them, with their address and a password of at least 6 characters:

```bash
docker compose exec app bin/rails runner 'User.find_by!(email: "them@example.com").update!(password: "a new password")'
```

### Something isn't working

This shows what the app has been saying:

```bash
docker compose logs --tail 100 app
```

If a domain won't open, check that its A record points at the server and that ports 80 and 443 are open, then look at `docker compose logs https`.

### Stop it

This stops it and keeps your boards. `./install` starts it again.

```bash
docker compose --profile https down
```

> [!CAUTION]
> Adding `--volumes` to that deletes every board, file and account for good.

## Work on it

Wobble is Ruby on Rails 8.1, Vue 3.5 and PostgreSQL.

### Run it

You need Ruby 4.0.10, Node 24 and PostgreSQL running. With nvm, `nvm install` picks the right Node.

```bash
git clone https://github.com/brobertsaz/wobble.git
cd wobble
bundle install
npm install
bin/rails db:prepare
npm run build && npm run build:css
bin/rails server
```

Then open <http://localhost:3000/users/sign_in> and sign in to the demo boards as `demo@example.com` / `demo-password`. (`bin/rails db:seed` adds them if they're missing.)

`Procfile.dev` runs the server and rebuilds the JavaScript and CSS as you edit. Start the server with `OPEN_SIGNUPS=1` to let anyone make an account.

### Test it

```bash
npm run build && npm run build:css
bundle exec rspec
npm test
```

The browser tests in `spec/system` need Chrome and the two builds above. Coverage reports land in `coverage`.

### Check the Ruby style

```bash
bundle exec rubocop
```

Add `-a` to fix what it safely can. The rules are in `.rubocop.yml`.

GitHub runs all the tests and RuboCop on every pull request, and again on `master` after a merge.

### Check for security holes

These look in the code, the gems and the npm packages. GitHub runs them on every pull request and once a week, and checks the JavaScript with CodeQL too.

```bash
bundle exec brakeman
bundle exec bundle-audit check --update
npm audit
```

[OpenSSF Scorecard](https://scorecard.dev/viewer/?uri=github.com/brobertsaz/wobble) scores how the repository is looked after, and Dependabot opens pull requests for updates.

Found a hole? [SECURITY.md](SECURITY.md) says how to report it privately.

### Find your way around

| Where | What |
| --- | --- |
| `app/models` | The rules: ordering, repeats, archive, import and export |
| `app/javascript/components` | The screens, in Vue |
| `app/javascript/lib/motion.js` | The wobble |
| `app/channels`, `app/javascript/lib/live.js` | Live updates, carried by PostgreSQL, so there's no Redis to run |
| `app/models/phone.rb`, `app/jobs` | Texts. Jobs wait in PostgreSQL and run inside the web server |
| `app/models/mail_service.rb`, `app/mailers`, `app/views/mailer` | Email |
| `app/models/slack_service.rb`, `app/models/slack_client.rb` | Slack |
| `app/models/concerns/notifiable.rb` | Who hears about what, and how |
| `app/controllers/mcp_controller.rb`, `app/tools` | What AI tools can read |
| `install`, `compose.yml`, `Dockerfile` | The install |
| `site` | The public web page, separate from the app. `npm run build:site` makes it one file, `site/dist/index.html`, that any web host can serve. Changes on `master` go to [thebob.dev/wobble](https://thebob.dev/wobble/) by themselves |

## Licence

[GNU AGPL, version 3](LICENSE). Use it, change it and run it for your team for free. If you let other people use a changed version, even just over the internet, you have to offer them its source under the same licence.

Wobble isn't made or endorsed by Trello or Atlassian.
