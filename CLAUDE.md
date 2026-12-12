# CLAUDE.md

KD2ETU's personal amateur radio page: APRS station links (aprs.fi) and a projects list. Served at kd2etu.net by Apache on the owner's Ubuntu Linode straight from a git clone in /var/www/kd2etu_ham_page.

- Keep it plain HTML and CSS: no CMS, framework, build step or JavaScript unless the owner asks.
- `index.html` has one block per station and per project, with comments saying how to add more; keep that copy-a-block structure.
- `style.css` follows the visitor's light/dark setting; check both when changing colors. Bump the `?v=` number on its `<link>` in `index.html` whenever it changes, so browsers don't pair new HTML with a cached old stylesheet.
- The hero is an inline SVG shore scene colored only through CSS classes in `style.css` (light = golden hour, dark = night). No `style` attributes or inline `<style>`, so a strict CSP stays possible. Animations stop under prefers-reduced-motion.
- `fonts/space-grotesk.woff2` (latin subset, OFL; license in `fonts/OFL.txt`) is self-hosted so the page loads nothing from other sites; `fonts/` is meant to be public.
- `deploy/kd2etu.conf` hides `.git`, README.md, CLAUDE.md and deploy/ from the web; any new repo-only file needs adding there.
- Public repo: no email address, home location, passcodes or other personal details beyond the callsign.
- Station roles on the page: -5 phone, -7 handheld (both by APRS SSID convention, not confirmed), -10 iGate, -11 marine bulletins, -12 marine bot (from the aprs_nynj_marinewx project).
