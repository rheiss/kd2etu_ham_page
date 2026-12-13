# Auto-deploy a static site with cron, flock and git pull

The server pulls from GitHub every few minutes, so a `git push` from your laptop goes live on its own. Nothing connects in to the server: no SSH key stored at GitHub, no open port, no runner. It suits a plain HTML/CSS site served straight from a git clone, with no build step.

Examples below use `/var/www/example_site` for the clone and `site-deploy` as the log tag; use your own.

## How it works

- **cron** runs the job every 5 minutes.
- **flock** makes sure only one copy runs at a time. If the last pull is still going (a slow or stuck network), the next one skips instead of piling up. The lock is released automatically when the job exits, even if it crashes, so it never gets stuck.
- **pull-deploy.sh** (in this folder) runs `git pull --ff-only` with a 2-minute time limit and prints one line: up to date, updated (with the new commits), or failed.
- **logger** sends that output to the system log (the systemd journal), which rotates itself.

`--ff-only` means the pull only moves forward to what's on GitHub. If files were edited on the server and an incoming change touches them, the pull stops and logs a failure instead of merging. The rule: never edit the site on the server; change it on your laptop and push.

## Setup

These steps assume Ubuntu with a user account of your own (not root), and the site already cloned at `/var/www/example_site` from a public repo.

1. **Own the clone** with your user, so the job doesn't need root. Git refuses to work in a folder owned by another user. The web server only needs to read the files, and still can.

   ```bash
   sudo chown -R $USER: /var/www/example_site
   ```

2. **Install the script** in your own `bin` folder:

   ```bash
   mkdir -p ~/bin
   cp /var/www/example_site/deploy/pull-deploy.sh ~/bin/
   chmod +x ~/bin/pull-deploy.sh
   ```

   Copying it out of the clone means a bad push can't change the script that does the pulling.

3. **Try it by hand:**

   ```bash
   ~/bin/pull-deploy.sh /var/www/example_site
   ```

   You should see `up to date at <commit>`.

4. **Schedule it.** Run `crontab -e` (no sudo) and add this line at the bottom:

   ```cron
   */5 * * * * flock -n /tmp/site-deploy.lock $HOME/bin/pull-deploy.sh /var/www/example_site 2>&1 | logger -t site-deploy
   ```

   Check it saved with `crontab -l`.

   The `*/5 * * * *` part is cron's schedule (every 5 minutes) and only works inside a crontab. Pasted into a shell, bash tries to run `*/5` as a command and fails.

## Reading the log

```bash
journalctl -t site-deploy                 # everything
journalctl -t site-deploy --since today   # today only
journalctl -t site-deploy -n 20           # last 20 lines
journalctl -t site-deploy -f              # follow live; Ctrl+C to stop
journalctl -t site-deploy | grep -E 'updated|FAILED'   # only changes and errors
```

It looks like this:

```
Dec 12 19:05:01 server site-deploy[4121]: up to date at 7452618
Dec 12 19:10:01 server site-deploy[4188]: updated 7452618 -> 9c1e2d4
Dec 12 19:10:01 server site-deploy[4188]: 9c1e2d4 Fix typo on the projects card
Dec 12 19:15:01 server site-deploy[4250]: up to date at 9c1e2d4
```

If `journalctl` says you can't see other users' messages, use `sudo`, or add yourself to the journal group once (then log out and back in):

```bash
sudo usermod -aG systemd-journal $USER
```

Many Ubuntu servers also copy the log to a text file: `grep site-deploy /var/log/syslog`.

To check that cron ran the job at all:

```bash
journalctl -u cron --since "15 min ago" | grep pull-deploy
```

## flock options

| Option | Effect |
|---|---|
| `-n` | Skip this run if another holds the lock. Best for cron. |
| `-w 60` | Wait up to 60 seconds for the lock, then give up. |
| (none) | Wait as long as it takes. Rarely what you want in cron. |

The lock file is an empty placeholder; it's fine for it to stay in `/tmp`. flock only coordinates jobs on the same machine that use the same lock file.

## Quieter, or no script at all

Every run logs a line, about 288 a day; the journal handles that easily. For a single cron line with no script, which logs only when something goes wrong:

```cron
*/5 * * * * flock -n /tmp/site-deploy.lock timeout 120 git -C /var/www/example_site pull --ff-only -q 2>&1 | logger -t site-deploy
```

Drop the `-q` to have git log "Already up to date." on every run instead.

## Troubleshooting

| Log line | Meaning and fix |
|---|---|
| `detected dubious ownership` | The clone is owned by another user. Redo step 1. |
| `Not possible to fast-forward` or `would be overwritten` | Files were changed or committed on the server. See them with `git -C /var/www/example_site status`; throw them away with `git -C /var/www/example_site reset --hard origin/main` (on the server only). |
| `Could not resolve host` | No network or DNS at that moment. The next run usually succeeds. |
| Nothing at all | Check `crontab -l` and the cron log above. |

## Notes

- Browsers cache stylesheets. When you change a CSS file, add or bump a version on its link (`style.css?v=3`) so visitors get the new one. Better still, have the web server send `Cache-Control: no-cache` for `.html` and `.css` files: browsers keep their copy but check with the server first, so a push shows up on the next page load.
- If your web server serves the clone directly, hide `.git` and repo-only files like this `deploy/` folder from the web.
- This pull only reads from GitHub. That's why it's safe on a public repo, unlike a GitHub Actions self-hosted runner, which can run code from other people's pull requests.
