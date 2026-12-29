# Beta server

One Linux server with Docker runs the API, PostgreSQL/PostGIS and an HTTPS proxy. Tried locally with test values; not yet on a real server.

## What you need

- A server with Docker Compose, Git and at least 2 GB of memory. Open only ports 22, 80 and 443.
- A domain name that points to the server.
- A private S3-compatible bucket, with a key that can read, write, delete and list only that bucket, and a lifecycle rule that deletes `uploads/` after one day.
- An SMTP account that may send as `MAIL_FROM`.

Check the location of the server and bucket against `docs/19-legal-and-content-compliance.md` first.

## First release

```sh
git clone https://github.com/vanthan04/local-review-platform.git
cd local-review-platform
cp deploy/settings.example deploy/settings
chmod 600 deploy/settings   # then fill it in
sh deploy/deploy.sh
curl https://<domain>/api/v1/health/ready
```

Make yourself an administrator after registering in the app:

```sh
cd deploy
docker compose --env-file settings exec backend node dist/cli/set-role.js <username> ADMIN
```

Never load `sample-places.sql` here: its places are made up.

## Later releases

`git pull`, then `sh deploy/deploy.sh`. It saves the database, applies migrations and replaces the API. Requests that are running finish first.

**Rollback:** `git checkout <earlier commit>`, then `sh deploy/deploy.sh`. This does not undo migrations. If the earlier version cannot work with the new tables, restore the backup that the failed release made.

## Backups

Run every night with `crontab -e`:

```
0 19 * * * sh /path/to/local-review-platform/deploy/backup.sh >> /var/log/local-review-backup.log 2>&1
```

Copy `deploy/backups` to another place as well: these files are lost together with the server. They contain personal data, so keep the copies private and delete them after two weeks too. Photos are not included; turn on versioning in the bucket.

`sh deploy/restore.sh deploy/backups/<file>` puts one back and keeps the replaced database under another name. Try this before inviting testers.
