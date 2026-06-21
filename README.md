# WrenchEngine — Tenant Isolation Exercise

Thanks for taking the time. This is a short, practical exercise that mirrors the kind
of work this role owns day-to-day. We care about **judgment**, not speed.

**Time box:** ~45–60 minutes. **AI tools (Claude, Cursor, Copilot, etc.) are encouraged** —
we build with AI every day, so we want to see *how you use them and where you override
them*, not whether you can avoid them.

---

## Context

WrenchEngine is the platform heavy-duty truck-repair shops run their whole business on.
It's **multi-tenant**: a tenant is an organization (a brand), and **no query may ever
cross a tenant boundary**. Real shops invoice real money on this data, so a cross-tenant
leak is a stop-ship bug.

This repo is a tiny slice of that world — `organizations → customers → service_orders →
invoices` — backed by PostgreSQL.

## The scenario

An AI assistant was asked to implement tenant isolation for this slice. It added
**Postgres row-level security (RLS)** plus a **per-request org-context helper**
(`withOrgContext`) that sets `app.current_org_id` before any query runs. A teammate
committed it to `main`.

**Your job is to review that change the way a senior would before it ships**, and decide:
is the isolation actually safe?

## What to do

1. **Get it running** (see below).
2. **Decide whether tenant isolation actually holds.** The repo ships a demo script and a
   test that probe it — use them, and add your own checks if you want. Treat the shipped
   demo as a *starting point*, not the full audit: **isolation must hold for every tenant
   table in this slice, not only the one the demo happens to read.**
3. **If it doesn't hold, fix it** — at the layer where isolation should actually live.
4. **Make the test prove it** — it should fail before your fix and pass after, and it
   should catch a regression if someone reintroduced the bug later.

## Getting started

### Prerequisites

- **Docker Desktop** (running) — provides the Postgres database. Check with `docker --version`.
- **Node.js 20+** and **npm** — check with `node --version`.

That's it. No global Postgres needed — the database runs in Docker on port **55432**, so it
won't collide with anything you already run on 5432.

### 1. Get the code

We've shared a **private repo** with your GitHub account and added you as a collaborator —
**accept the invite** (check your email or github.com/notifications), then clone it and work
on a branch:

```bash
git clone https://github.com/<owner>/<your-exercise-repo>.git
cd <your-exercise-repo>
git checkout -b fix/tenant-isolation        # do your work on a branch
```

### 2. Start the database

```bash
docker compose up -d        # starts Postgres and auto-seeds two orgs of data
```

Wait a few seconds for it to be ready (`docker compose ps` should show `healthy`).

### 3. Install dependencies and run it

```bash
npm install
npm run demo                # exercises the isolation as "Org A"
npm test                    # runs the isolation test suite
```

The seed contains **Org A (Acme Fleet)** and **Org B (Rival Trucking)**. From within Org A's
context you should never be able to see any of Org B's rows.

### 4. When you're done

```bash
git add -A
git commit -m "Fix tenant isolation"
git push -u origin fix/tenant-isolation
```

Then open a pull request (GitHub will prompt you after the push), fill in the PR description
as described below, and send us the **PR link + your screen recording**.

### Resetting the database

If you want a clean slate (re-runs the seed from scratch):

```bash
docker compose down -v && docker compose up -d
```

> The schema/seed in `db/init/` only runs on a **fresh** volume, so if you change those
> files you must `docker compose down -v` first for the changes to take effect.

### Troubleshooting

- **`port is already allocated` / `address already in use`** — something else is on host
  port 55432. Stop it, or change the `55432:5432` line in `docker-compose.yml` (and set
  `PGPORT` to match when you run the app).
- **Tests can't connect / `ECONNREFUSED`** — the DB isn't ready yet. Give
  `docker compose up -d` a few seconds, or check `docker compose logs db`.
- **Docker isn't running** — start Docker Desktop and try `docker compose up -d` again.

## What to submit — BOTH of these

1. **A pull request** containing your fix — and **treat the PR description like one you'd
   open on our team.** A clear, well-structured write-up is part of what we're assessing:
   reviewing changes is the core of this role, so how you *communicate* a fix matters as much
   as the fix. Walk a reviewer through:
   - **Your verdict on the committed isolation** — would you ship it as-is? Why / why not?
   - **The bug(s) and the root cause** — what they were, and what actually made it unsafe.
   - **Your fix and why it's safe now** — including *which layer* you fixed it at.
   - **How you proved it** — what the tests demonstrate, and how they fail closed.
   - **One design question:** the app connects to Postgres as the role that *owns* these
     tables. Is that the right choice for tenant isolation? If not, what would you change,
     and why? (A few sentences is fine — we're after your reasoning.)

   We will pull your branch and re-run it, so make sure `npm test` passes on a fresh clone.

2. **A 30–60 minute screen recording** narrating your reasoning as you work — how you
   investigated, what your AI tools suggested, and anywhere you disagreed with them.

## Ground rules

- Using AI is fine and expected — but **you own every line** you submit.
- Don't just make the test pass; make the system *correct*. A test that passes while the
  underlying data is still reachable across tenants is worse than no test.
- Keep it focused. We're not looking for a rewrite — we're looking for the right fix and a
  clear account of why it's right.

Questions about scope? Make a reasonable assumption, state it in your PR, and move on.
