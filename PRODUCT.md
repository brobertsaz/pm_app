# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users
Primary: small teams and individuals who use Trello and are fed up with its redesign, limits and prices. They have years of cards they do not want to lose, and want to move without starting over.

## Product Purpose
Boards, lists and cards for running projects, plus one page that shows what is due today across every board. Success is someone moving off Trello with their history intact and opening Today each morning.

## Positioning
Brings a whole Trello board across, including comments and files, and the cards move like jello.

## Operating Context
Used daily on a computer, sometimes on a phone. People arrive with a Trello board export and, for files and older comments, their own Trello API key.

## Capabilities and Constraints
- Works today: boards, coloured lists, cards, labels, checklists with due dates, comments, files, repeating cards, cards that wait on other cards, archive, search across boards, optional points and a progress chart with an estimated finish date against a target, calendar, Today page, light and dark themes, plain or in five jello flavours, Trello import, full board export with files, board invites by link, assigning people to cards, live updates while people look at the same board, and texts through the server owner's own Twilio account (put on a card, a comment on a card of yours, due today). Anyone can run their own copy with `./install`; its first visitor makes the first account. The person who makes a board owns it: only they can invite, remove people or delete it.
- Notifications by email, text or Slack: put on a card, an @mention, a comment on a card of yours, due today. Each person picks which; email and Slack start off. A board's owner can have new cards posted to a Slack channel. Nothing comes back from Slack.
- Not built: browser or phone-app notifications, view-only access. Never imply any of these on a public page.
- The app isn't hosted, so the public page (`site/`, a plain file apart from the app, at thebob.dev/wobble) sends people to the code instead of a sign-up, and accounts can only be made through a board's invite link, as the first one of a new install, or when the server runs with OPEN_SIGNUPS=1.
- Licensed under the GNU AGPL, version 3. The repository is public.
- Undecided: price, launch date. Public pages say nothing about them.

## Brand Commitments
- "Wobble" is a stand-in name, not checked for trademarks. Keep it in one place so it is easy to change.
- Say "jello", not "jelly", on public pages: it echoes Trello. It describes how things move and is never the product's name. Jell-O is someone else's brand, so don't write it that way.
- Trello is named to say what people are leaving and what gets imported. No Trello logo, no suggestion of endorsement.

## Evidence on Hand
- The working app, which can be shown with made-up cards.
- No customers, testimonials, usage numbers or press. Do not invent any.
- The owner's real imported board is private and never appears in public material.

## Product Principles
- Your work is yours: everything that comes in can be taken out.
- Today first: what is due matters more than how it is filed.
- Movement is playful, but never slows the work down.

## Accessibility & Inclusion
Wobble and 3D stay still for people who ask for reduced motion. Text contrast is at least 4.5:1. Colour is never the only cue.
