# minesweeper

A minesweeper game you play from a GitHub profile README. Everyone who visits
plays the same board.

The board is 6x6 with 5 mines. Click a cell to reveal it, or click the small
button under it to toggle a flag. Your first click always opens an area, and
you can place at most 5 flags. When a game ends, the next click or flag starts a
new one. Each IP can act at most once per second.

## How it works

The profile README is an HTML table of images and links pointing at this
server. Each image is the current sprite for a cell. Each link applies a move,
then redirects back to the profile, which reloads with the new images.

This is the live board, the same one shown on my profile. Moves you make here
send you to the profile afterwards.

<!-- BEGIN minesweeper -->
<table cellspacing="0" cellpadding="0" border="0">
  <tr>
    <td><a href="https://xl4624-mines.duckdns.org/click/0/0"><img src="https://xl4624-mines.duckdns.org/cell/0/0" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/0/0"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/0/1"><img src="https://xl4624-mines.duckdns.org/cell/0/1" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/0/1"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/0/2"><img src="https://xl4624-mines.duckdns.org/cell/0/2" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/0/2"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/0/3"><img src="https://xl4624-mines.duckdns.org/cell/0/3" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/0/3"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/0/4"><img src="https://xl4624-mines.duckdns.org/cell/0/4" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/0/4"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/0/5"><img src="https://xl4624-mines.duckdns.org/cell/0/5" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/0/5"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
  </tr>
  <tr>
    <td><a href="https://xl4624-mines.duckdns.org/click/1/0"><img src="https://xl4624-mines.duckdns.org/cell/1/0" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/1/0"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/1/1"><img src="https://xl4624-mines.duckdns.org/cell/1/1" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/1/1"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/1/2"><img src="https://xl4624-mines.duckdns.org/cell/1/2" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/1/2"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/1/3"><img src="https://xl4624-mines.duckdns.org/cell/1/3" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/1/3"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/1/4"><img src="https://xl4624-mines.duckdns.org/cell/1/4" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/1/4"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/1/5"><img src="https://xl4624-mines.duckdns.org/cell/1/5" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/1/5"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
  </tr>
  <tr>
    <td><a href="https://xl4624-mines.duckdns.org/click/2/0"><img src="https://xl4624-mines.duckdns.org/cell/2/0" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/2/0"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/2/1"><img src="https://xl4624-mines.duckdns.org/cell/2/1" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/2/1"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/2/2"><img src="https://xl4624-mines.duckdns.org/cell/2/2" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/2/2"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/2/3"><img src="https://xl4624-mines.duckdns.org/cell/2/3" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/2/3"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/2/4"><img src="https://xl4624-mines.duckdns.org/cell/2/4" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/2/4"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/2/5"><img src="https://xl4624-mines.duckdns.org/cell/2/5" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/2/5"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
  </tr>
  <tr>
    <td><a href="https://xl4624-mines.duckdns.org/click/3/0"><img src="https://xl4624-mines.duckdns.org/cell/3/0" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/3/0"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/3/1"><img src="https://xl4624-mines.duckdns.org/cell/3/1" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/3/1"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/3/2"><img src="https://xl4624-mines.duckdns.org/cell/3/2" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/3/2"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/3/3"><img src="https://xl4624-mines.duckdns.org/cell/3/3" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/3/3"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/3/4"><img src="https://xl4624-mines.duckdns.org/cell/3/4" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/3/4"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/3/5"><img src="https://xl4624-mines.duckdns.org/cell/3/5" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/3/5"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
  </tr>
  <tr>
    <td><a href="https://xl4624-mines.duckdns.org/click/4/0"><img src="https://xl4624-mines.duckdns.org/cell/4/0" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/4/0"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/4/1"><img src="https://xl4624-mines.duckdns.org/cell/4/1" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/4/1"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/4/2"><img src="https://xl4624-mines.duckdns.org/cell/4/2" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/4/2"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/4/3"><img src="https://xl4624-mines.duckdns.org/cell/4/3" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/4/3"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/4/4"><img src="https://xl4624-mines.duckdns.org/cell/4/4" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/4/4"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/4/5"><img src="https://xl4624-mines.duckdns.org/cell/4/5" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/4/5"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
  </tr>
  <tr>
    <td><a href="https://xl4624-mines.duckdns.org/click/5/0"><img src="https://xl4624-mines.duckdns.org/cell/5/0" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/5/0"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/5/1"><img src="https://xl4624-mines.duckdns.org/cell/5/1" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/5/1"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/5/2"><img src="https://xl4624-mines.duckdns.org/cell/5/2" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/5/2"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/5/3"><img src="https://xl4624-mines.duckdns.org/cell/5/3" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/5/3"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/5/4"><img src="https://xl4624-mines.duckdns.org/cell/5/4" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/5/4"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
    <td><a href="https://xl4624-mines.duckdns.org/click/5/5"><img src="https://xl4624-mines.duckdns.org/cell/5/5" width="32" height="32" alt=""/></a><a href="https://xl4624-mines.duckdns.org/flag/5/5"><img src="https://xl4624-mines.duckdns.org/flag_button.png" width="32" height="14" alt="flag"/></a></td>
  </tr>
</table>
<!-- END minesweeper -->

<img src="https://xl4624-mines.duckdns.org/wins.svg" alt="wins"/> <img src="https://xl4624-mines.duckdns.org/losses.svg" alt="losses"/>

## Running locally

```bash
PROFILE_URL=http://localhost:8080/ dune exec bin/main.exe
```

`PROFILE_URL` is where the browser goes after a move; `http://localhost:8080/`
is the server's own test page. Other settings (port, state file, rate limit,
log size) are environment variables with defaults at the top of
`bin/main.ml`.

## The profile snippet

```bash
python3 scripts/gen_readme.py --server https://your.server.url
```

prints the table to paste into the profile README.

## Assets

```bash
python3 scripts/gen_sprites.py
```

regenerates `assets/*.png`.

## Deploying

`deploy/bootstrap.sh` sets up a fresh Ubuntu host: it builds the server,
installs it as a systemd service, and puts Caddy in front for HTTPS. It's safe
to run again, and the GitHub workflow runs it on every push to `main`. The game
state lives in `/var/lib/minesweeper/`, so it survives redeploys.
