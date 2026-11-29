# TODO

Open work for this repo, roughly in priority order within each section.
Tick items off here (or delete them) in the same commit that does them.

## Next up (manual, outside the repo)

- [ ] **Roll out the ssh-agent + dotfiles-map change** on each machine: `./update.sh`, then log out and back in (environment.d is only read at login). Check: `systemctl --user is-active ssh-agent`, `echo $SSH_AUTH_SOCK` ends in `ssh-agent.socket`, first `git pull` asks for the passphrase, the second doesn't.
- [ ] Delete the old `Host github.com` block from `~/.ssh/config` on each machine; `~/.ssh/config.d/github.conf` replaces it. Keep anything private (homelab hosts) in `~/.ssh/config`, it never goes in the repo.
- [ ] Delete `~/.config/vivaldi-flags.conf`: Arch's `vivaldi` wrapper only reads `vivaldi-stable.conf`, so it does nothing.
- [ ] **Vivaldi rice rollout on prometheus**: after `./update.sh`, delete the copies the tarball put in the old flat location (`~/.config/hypr/scripts/{vivaldi-rice,render-template,generate-thunar-css,generate-vivaldi-css}.sh`; drift-check lists them as LIVE-ONLY), then quit Vivaldi and run `~/.config/hypr/scripts/vivaldi/vivaldi-rice.sh render` once so the launcher override points at the new path. `status` should show the new path on the `launcher:` line.
- [ ] Clean up the accidental tarball extraction in `~`: `~/config`, `~/scripts`, `~/README.md` (check `~/README.md` isn't something of yours first).
- [ ] **Vivaldi settings:** capture with `tools/capture-vivaldi.sh`, review the diff, commit. Capture is an allowlist; if a setting you changed doesn't show up, find its key (paths only: compare `Preferences.rice-orig` with `Preferences`) and add its section.
- [ ] **Bookmarks: decide** sanitized-public, `age`-encrypted, or Vivaldi Sync. Until then `config/vivaldi/Bookmarks` (182 entries, public) stays as is, and is NOT refreshed by capture-vivaldi.sh's whole-file copy until that decision.
- [ ] **Vivaldi rice visual check** on the real browser: tabs, address bar dropdown, Quick Commands, menus, start page. Fix selectors via `vivaldi-rice.sh inspect`. Nothing has been looked at on real Vivaldi yet.
- [ ] Laptop: launch Vivaldi once, quit, `vivaldi-rice.sh setup`, Dark Reader import.
- [ ] The old full `config/vivaldi/Preferences` (sessions, sign-in/sync state, save-file paths) is still in git history. Decide whether to scrub it (`git filter-repo --path config/vivaldi/Preferences --invert-paths`, then re-add the current file and force-push) or accept it.
- [ ] Delete dead remote branches: `dev` (August, never merged), `repo-overhaul` and `bump-sources` (both merged).
- [ ] Run `tools/drift-check.sh` on prometheus and triage every UNMANAGED entry: add it to `scripts/lib/dotfiles.sh` + `config/`, or to `tools/drift-ignore.txt`. Expected candidates: `xfce4` (Thunar's own settings live in `xfconf/xfce-perchannel-xml/thunar.xml`), `yazi` (`yazi.toml`/`keymap.toml` if hand-written), `mpv`, `wireplumber` (any Bluetooth fixes), `xdg-desktop-portal` (`portals.conf`), `autostart`, `job-pipeline`.
- [ ] Enable **Settings → Actions → General → Workflow permissions → "Allow GitHub Actions to create and approve pull requests"**, then run **Actions → bump-sources → Run workflow** once by hand to confirm CI works on GitHub's runners (first run ever; expect a fix or two).
- [ ] Laptop (`prometheus-laptop`, hostname already set): reset to `origin/main`, clear AUR/manual leftovers, `./update.sh`.
- [ ] Laptop GPU check: `hyprctl systeminfo | grep -i gpu` (Hyprland should render on the Intel iGPU) and `nvidia-smi` (no processes while idle).

## Features

- [ ] **Second rice.** Switching works but there's only retrowave: copy `config/rices/retrowave/`, change palette + wallpaper.
- [ ] **Pin Burp Suite and the Nix installer** in `packages/sources.txt`; both still download "latest" at install time, the last unpinned installs.
- [ ] **Neovim plugins in the bump pipeline.** `config/nvim/lazy-lock.json` is pinned but never bumped; add a `Lazy update` + VM test step to `tools/bump-sources.sh`.
- [ ] **Per-host Hyprland settings.** Let `hosts/` carry more than `skip=`: a per-host Lua overlay (monitors, env) loaded by `hyprland.lua`, starting with the laptop's 4K panel.
- [ ] **NVIDIA runtime power management on the laptop** (dGPU fully off when idle), if battery life needs it after the GPU check.
- [ ] **Sign commits with the SSH key** (`gpg.format = ssh`, `user.signingkey`, `commit.gpgsign = true` in `config/git/config`, plus an `allowed_signers` file). Free now that the agent holds the key; gets the Verified badge on GitHub.
- [ ] **Drift check inside `update.sh`**: run `tools/drift-check.sh` before the dotfiles stage and stop on LOCAL-EDIT/CONFLICT unless `--force`, instead of only reporting moved-aside files afterwards.
- [ ] **Custom icon theme** matching the sharp/bevel aesthetic. Multi-session scope.

## Testing

- [ ] **Session test in the VM.** The checks stop at "installed and configured": add SDDM autologin for `tester`, then assert Hyprland and Quickshell are running with no QML errors in the Quickshell log, and grab a screenshot (`grim`) as a run artifact.
- [ ] **Rollback + backup test in the VM.** Attach a throwaway disk labelled `CAS-BACKUP`, run `snap-backup`, break something, `snap-rollback --baseline`, reboot, verify.
- [ ] **Dotfile checks in the VM**: after install, `tools/drift-check.sh` reports zero MISSING/LOCAL-EDIT/LIVE-ONLY, `ssh-agent.service` is active, and `SSH_AUTH_SOCK` in the session points at it.
- [ ] **Secret scan in the pre-commit hook** (`gitleaks`, official repos): this is a public repo that captures browser and shell config.
- [ ] **Preflight checks in `00-preflight.sh`**: btrfs root on `@`, the expected subvolumes, no `subvolid=` in fstab, systemd-boot, NetworkManager — fail before stage 01 instead of halfway through.

## Polish

- [ ] `vivaldi-rice.sh`: `is_running` matches any `vivaldi-bin`, so a running Vivaldi Snapshot blocks applying to Stable; `launch` swallows apply errors silently; `render-template.sh` can't handle multi-line values; the blanket `#browser *` border-radius rule will look wrong on a rounded rice.
- [ ] Dark Reader import is manual after every switch (extension storage has no external write path). Real fix is a file-driven replacement; cheap fix is rendering a copy into `~/Downloads`.

- [ ] `config/hypr/modules/monitors.lua` still writes a debug log to `/tmp/monitor-scale-debug.log` on every monitor event; remove it or gate it behind a flag.
- [ ] Run Quickshell as a systemd user service (via uwsm) instead of `quickshell &` in `autostart.lua`, so it restarts if it crashes.
- [ ] Move fixed `/tmp/*.log` paths (`qs.log`, `generate-hyprlock.log`) to `$XDG_RUNTIME_DIR`.
- [ ] Quickshell polling: `WorkspaceIndicator.qml` polls every 1s where Hyprland IPC events could drive it, and ~10 other timers poll; worth a pass for laptop battery.
- [ ] `config/hypr/modules/theme.lua`: decide on the active border (gradient vs flat bevel) and drop the stale "needs updating" comment.
- [ ] Jazz autoplay in `autostart.lua` assumes `~/Music/jazz` exists; skip it when it doesn't.
- [ ] The VM's persistent package cache (`~/.cache/camarena-arch-setup/vm/pkgcache.qcow2`) grows forever; prune it with `paccache` from `vm.sh` now and then.
