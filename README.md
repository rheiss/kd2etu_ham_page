# KD2ETU ham page

https://kd2etu.net

A personal amateur radio page: links to my APRS stations on aprs.fi, and my radio projects. Plain HTML and CSS: no CMS, no database, no build step, no JavaScript. Apache serves the files as they are.

| File | What it is |
|------|------------|
| `index.html` | the page |
| `style.css` | the look; light and dark follow the visitor's system setting |
| `fonts/` | Space Grotesk (headings), self-hosted, with its license (`OFL.txt`) |
| `deploy/kd2etu.conf` | Apache virtual host for the Linode |

## Editing

Open `index.html` in a browser to preview; no server needed.

- **Add a station:** copy one `<article class="station">` block in the Stations section and change the callsign in its links (`Map`, `Info`, `Raw packets`) and the description.
- **Add a project:** copy the commented-out `<article class="project">` block at the end of the Projects section.
- **The picture at the top** is an SVG drawing inside `index.html` (antenna, boat, lighthouse). Its colors live in `style.css` under the scene classes: golden hour in light mode, night in dark mode. Give its shapes a `class`, never a `style="..."` attribute, so a strict Content-Security-Policy keeps working.
- **The bot goes live:** remove `<span class="tag soon">coming soon</span>` from KD2ETU-12.

aprs.fi link formats, for any callsign-SSID:

| Link | URL |
|------|-----|
| Map | `https://aprs.fi/#!call=a%2FKD2ETU-11` |
| Station info | `https://aprs.fi/info/a/KD2ETU-11` |
| Raw packets | `https://aprs.fi/?c=raw&call=KD2ETU-11` |
| Messages | `https://aprs.fi/?c=message&call=KD2ETU-12` |
| All my SSIDs | `https://aprs.fi/#!call=a%2FKD2ETU*` |

## Deploying on the Linode (Ubuntu, Apache)

One time:

```bash
sudo git clone https://github.com/rheiss/kd2etu_ham_page.git /var/www/kd2etu_ham_page
sudo cp /var/www/kd2etu_ham_page/deploy/kd2etu.conf /etc/apache2/sites-available/
sudo a2enmod headers && sudo a2ensite kd2etu
sudo apachectl configtest && sudo systemctl reload apache2
```

The virtual host serves the clone directly, and never serves `.git`, `README.md`, `CLAUDE.md` or `deploy/`.

**HTTPS.** In DNS, point `kd2etu.net` and `www.kd2etu.net` at the Linode (`A` records; with Cloudflare they can be proxied), then:

```bash
sudo apt install -y certbot python3-certbot-apache
sudo certbot --apache -d kd2etu.net -d www.kd2etu.net
```

Certbot adds the HTTPS site and renews the certificate on its own. If the names are proxied by Cloudflare, set Cloudflare's SSL/TLS mode to **Full (strict)**.

**Updating** after pushing a change:

```bash
sudo git -C /var/www/kd2etu_ham_page pull
```

No reload is needed; Apache serves the new files right away.

To have the server pull on its own every few minutes (cron, flock and a small script that logs each run), see [deploy/AUTO_DEPLOY.md](deploy/AUTO_DEPLOY.md).
