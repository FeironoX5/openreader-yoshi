# OpenReader-Yoshi

Kindle Touch / K5 (`yoshi`, firmware 5.3.7.3) boot takeover for OpenReader:
after the stock Kindle framework has started and settled, OpenReader replaces
the Amazon UI and offers a single button — **Boot KOReader**.

The original upstream OpenReader UI (settings, network manager, clock, system
info, toolbar) is intentionally gone. This build is one launcher with one job.

## How it boots

1. `openreader-boot.conf` (Upstart, `start on started framework`) waits for the
   framework, settles 5 s, recovers the wall clock (`timekeeper.sh restore`),
   then `setsid`-detaches `boot-replacement.sh` so the job itself can exit.
2. `boot-replacement.sh` reasserts the Amazon-free state (stops the UI jobs
   except `cmd` for Wi-Fi routing/DNS, keeps framework parts SIGSTOPped),
   tracks boot state persistently under `/mnt/us/.openreader` (one-shot
   KindleOS boot, a latched boot-failure flag, a boot counter), guards the
   first seconds against a paused EPDC, re-arms the NiLuJe `linkss`
   screensaver mount if present, and starts `wake-watcher.sh`.
3. `touch-launcher.sh` reads the IR touchscreen (`/dev/input/event3`, raw
   0..4095 → 600×800 panel) and offers one button: KOReader. The handoff to
   koreader runs synchronously with no-op `start`/`stop` shims on PATH so
   koreader's own service management cannot flip Amazon state; state is
   reasserted on return.
4. `wake-watcher.sh` repaints the launcher (`redraw-openreader.sh`) when
   powerd returns to active, and guards the EPDC resume window.

## Install / uninstall

```
sh install.sh     # copies openReader/ to /mnt/us/extensions/openReader,
                  # installs the upstart config last, does not reboot
sh uninstall.sh   # removes /etc/upstart/openreader-boot.conf only
```

One-shot KindleOS boot: create `/mnt/us/BOOT_KINDLEOS` (USB) or, from the
launcher's recovery path, `/mnt/us/.openreader/boot-kindleos-once`.

## Scope notes

- K5-only (`yoshi`, 5.3.7.3). No jailbreak, no KOReader bundled.
- Wi-Fi must be configured in stock KindleOS first (`cmd` is kept on purpose
  so routing/DNS survive while the framework is stopped).
- Timekeeping: `timekeeper.sh` checkpoints the last known-good epoch on
  `/mnt/us/.openreader` and restores it at boot for hardware that loses the
  clock; auto-time updates are disabled so the restored value survives.
- EPDC: `epdc-resume.sh` (via `evemu`/luajit ioctls) resumes the framebuffer
  only when the driver reports it paused.
