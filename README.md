# e-spacios Local Development Environment

**Get the engineer working in 30 minutes** — Docker setup that matches production exactly (PHP 5.4 + MySQL 5.6 + Apache).

No more "I can't get my local copy working." This sidesteps every common pain point.

---

## What this gives the engineer

When `docker-compose up` finishes:

| URL | What it is |
|---|---|
| `http://localhost:8080` | The e-spacios site (running locally) |
| `http://localhost:8081` | phpMyAdmin (DB management — production Plesk's is broken) |
| `http://localhost:8025` | MailHog inbox (catches all emails so dev doesn't spam real users) |
| `localhost:3307` | MySQL (for connecting via TablePlus / Sequel Pro / MySQL Workbench) |

All four containers, isolated from the engineer's Mac, matching production.

---

## Prerequisites

The engineer needs:

1. **Docker Desktop** — https://www.docker.com/products/docker-desktop (free, ~5 min install)
2. **The e-spacios codebase** — they should have it (you sent the 13.8GB extract earlier)
3. **A production database dump** — see "Get the DB dump" below

That's it. No PHP install needed on their Mac. No MySQL install needed. No Apache configuration. Docker handles all of it.

---

## Setup (30 minutes total)

### Step 1: Get the files (5 min)

Unzip the `espacios-dev-environment.zip` into a folder. You'll get:

```
espacios-dev-environment/
├── Dockerfile               ← How to build the PHP container
├── docker-compose.yml       ← Orchestrates the containers
├── docker/
│   ├── apache-vhost.conf    ← Apache config inside container
│   └── php.ini              ← PHP config inside container
├── codebase/                ← (empty — engineer drops codebase here)
├── mysql-init/              ← (empty — engineer drops DB dump here)
├── logs/                    ← (auto-created — Apache logs land here)
└── README.md                ← This file
```

### Step 2: Drop the codebase (2 min)

Copy the e-spacios codebase into the `codebase/` folder.

The folder structure should end up like:

```
espacios-dev-environment/
└── codebase/
    └── httpdocs1/         ← This is the webroot
        ├── index.php
        ├── apps/
        ├── chunks/
        ├── core/
        ├── handlers/
        ├── html/
        └── ...
```

**Important:** the codebase must include the `httpdocs1/` folder. The Apache config inside the container expects `DocumentRoot /var/www/html/httpdocs1` to match production.

### Step 3: Get the DB dump (10-15 min)

The site is empty without data. Get a copy of the production DB:

**Option A: Via Plesk** (if it works)
1. Login to Plesk: `https://e-spacios.com:8443`
2. Tools & Settings → Database Servers → Find `espacios_espacios2`
3. Export → SQL → Download

**Option B: Via SSH** (if Plesk DB tools are broken — likely)
1. SSH into the server (ask the owner for credentials)
2. Run: `mysqldump -u espacios_root -p espacios_espacios2 > espacios_dump.sql`
3. Download the file via SFTP

**Option C: Ask Media Temple support**
Email Media Temple support: "Please provide a fresh dump of database `espacios_espacios2` for our development team."

Once you have the dump file, **rename it to `00-restore.sql` and put it in `mysql-init/`**:

```
espacios-dev-environment/
└── mysql-init/
    └── 00-restore.sql       ← The database dump
```

The `00-` prefix ensures it runs first when MySQL boots.

### Step 4: Boot the environment (5 min first time)

Open Terminal in the `espacios-dev-environment/` folder. Run:

```bash
docker-compose up -d
```

First time takes 5-10 minutes (downloading PHP 5.4 image, MySQL image, importing your DB dump).

Subsequent starts: ~30 seconds.

### Step 5: Verify it works (5 min)

Open your browser:

1. **`http://localhost:8080`** — Should show the e-spacios homepage. If you see the login page, the property listings, and the language selector — it works.

2. **`http://localhost:8081`** — phpMyAdmin login screen. Log in with:
   - Username: `espacios_root`
   - Password: `localdevpassword`
   You should see your full database with all tables.

3. **`http://localhost:8025`** — MailHog inbox (will be empty until something tries to send mail).

If all three load, the environment is working.

---

## Now what?

The engineer can:

✅ Edit any file in `codebase/` and refresh the browser to see changes
✅ Run SQL migrations in phpMyAdmin without affecting production
✅ Test magic link emails (they appear in MailHog instead of being sent)
✅ Test the Stripe integration in test mode
✅ Test the social media auto-post hooks (with test/dummy tokens)
✅ Break things, reset the DB, try again — all without touching production

---

## Common operations

### Stop the environment
```bash
docker-compose down
```

### Stop AND wipe the DB (full reset)
```bash
docker-compose down -v
```
This deletes the MySQL volume. Next `docker-compose up` re-imports the dump from `mysql-init/00-restore.sql`. Good for "I broke everything, start over."

### View Apache logs
```bash
docker-compose logs -f php-apache
# or just tail:
tail -f logs/apache/error.log
```

### View MySQL logs
```bash
docker-compose logs -f mysql
```

### Open a shell inside the PHP container
```bash
docker-compose exec php-apache bash
# Now you can run: php --version, ls /var/www/html, etc.
```

### Run a SQL file against the DB
```bash
docker-compose exec mysql mysql -uespacios_root -plocaldevpassword espacios_espacios2 < your-migration.sql
```

### Re-import the DB dump from scratch
```bash
docker-compose down -v
docker-compose up -d
```

---

## Troubleshooting

### "Port 8080 already in use"

Something else is on port 8080. Edit `docker-compose.yml`, change `"8080:80"` to `"8090:80"` (or any free port). Same for 8081, 8025, 3307 if needed.

### "MySQL container won't start"

Check the dump file. If it's a fresh boot and the SQL has syntax errors, MySQL crashes. Common causes:
- Dump file is too big (over 1GB) — split it
- Dump uses a stored procedure with `DEFINER='someone@somewhere'` that doesn't exist locally — find/replace `DEFINER=...` to remove these clauses
- Dump uses character set the local MySQL doesn't have — usually fine, but if not, edit the SET NAMES line at the top

### "Site loads but says 'database connection error'"

The codebase has hardcoded DB hostnames in config files. Find files like:
- `httpdocs1/config/db.config.php`
- `httpdocs1/core/dbconfig.php`
- `httpdocs1/configuration.php`

Update the host from `localhost` (or whatever production says) to `mysql` (the Docker service name).

Or, easier: leave production config alone and create an override:

```php
// httpdocs1/config/local.config.php  (not committed to git)
if (getenv('ESPACIOS_ENV') === 'development') {
    $db_host = 'mysql';
    $db_user = 'espacios_root';
    $db_pass = 'localdevpassword';
    $db_name = 'espacios_espacios2';
}
```

And include it from the main config.

### "Site loads but images don't appear"

The codebase has absolute URLs like `https://e-spacios.com/images/foo.jpg`. Either:
1. Add `127.0.0.1 e-spacios.local` to your `/etc/hosts` and access via `http://e-spacios.local:8080`
2. Find/replace absolute URLs to relative ones (only on local copy, not production)

### "I edited a file but the change doesn't show"

Apache caching. Two fixes:
- Hard reload in browser (Cmd+Shift+R)
- The Dockerfile has `opcache.validate_timestamps = 1` so PHP caches should refresh — but if not, restart: `docker-compose restart php-apache`

### "Slow on Mac (especially M1/M2)"

The PHP 5.4 image is x86 only. On Apple Silicon, it runs through Rosetta emulation = ~2× slower than native. This is expected. Production is also slow on its old hardware, so dev being slow isn't a real issue. If it becomes intolerable, consider running the dev environment on a Linux VM or DigitalOcean droplet ($6/month) instead of locally.

### "PHP 5.4 image won't pull"

Docker Hub has occasionally throttled deprecated images. If it fails, try:
```bash
docker pull --platform linux/amd64 php:5.4-apache
```

If still failing, the engineer can use `php:7.0-apache` as a near-equivalent. Most code works. Some `mysql_*` calls will deprecation-warning but still function.

---

## What this environment is NOT

- **NOT a staging server.** Don't put this on the public internet. Containers expose ports 8080/8081/8025/3307 to localhost only.
- **NOT identical to production.** Production has 16 years of cron jobs, log rotations, mail server config, IP allowlists, etc. that this Docker setup doesn't replicate. After dev work, always test on staging before production.
- **NOT a substitute for backups.** The DB volume in Docker is local. If the engineer's Mac dies, that volume goes with it. Production backups are separate.

---

## When local feels like overkill

Honestly, for a 16-year-old PHP site, **a staging server is often easier than local Docker.** If the engineer struggles with Docker too, just give them staging access and move on.

The other zip in this delivery (`espacios-staging-server-setup.zip`) walks Media Temple through provisioning a staging server. That's the "skip local entirely" path.

Both are valid. Pick what fits the engineer's preference.

---

## Quick reference card

```bash
# Start
docker-compose up -d

# Stop
docker-compose down

# Stop + wipe DB
docker-compose down -v

# Logs
docker-compose logs -f

# Shell into PHP container
docker-compose exec php-apache bash

# Shell into MySQL
docker-compose exec mysql mysql -uespacios_root -plocaldevpassword espacios_espacios2

# Restart one service
docker-compose restart php-apache
```

Good luck. The engineer should be productive within an hour of starting this setup.
