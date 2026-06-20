# Disable Firefox Updates

Tired of getting annoying pop-ups from Firefox wanting to be updated? Fear no more, this repo provides a simple script to disable automatic update checks and notifications on **macOS**, **Linux**, and **Windows**. You can still update manually whenever you want via Help > About Firefox.

## Quick start

### macOS / Linux

```bash
chmod +x disable-updates.sh
./disable-updates.sh
```

### Windows (PowerShell as Administrator)

```powershell
.\disable-updates.ps1
```

## Re-enable updates

### macOS / Linux

```bash
./disable-updates.sh --revert
```

### Windows

```powershell
.\disable-updates.ps1 -Revert
```

## What it does

The scripts configure Firefox's enterprise policy engine to stop background update checks and notifications, while still allowing you to update manually when you choose to.

The policy settings applied are:

```json
{
  "ManualAppUpdateOnly": true,
  "AppAutoUpdate": false
}
```

- **ManualAppUpdateOnly** — stops background update checks and notifications, but still lets you update via Help > About Firefox
- **AppAutoUpdate** — prevents Firefox from automatically downloading and applying updates

| OS | Method |
|---|---|
| macOS | `defaults write /Library/Preferences/org.mozilla.firefox` (official Mozilla method) |
| Windows (64-bit) | `C:\Program Files\Mozilla Firefox\distribution\policies.json` |
| Windows (32-bit) | `C:\Program Files (x86)\Mozilla Firefox\distribution\policies.json` |
| Linux (standard) | `/usr/lib/firefox/distribution/policies.json` |
| Linux (Debian/Ubuntu) | `/etc/firefox/policies/policies.json` |

The script auto-detects the correct method for your system.

On macOS, the `defaults` system is used per [Mozilla's official documentation](https://github.com/mozilla/policy-templates/blob/master/mac/README.md) — no app bundle modification needed.

## Verifying

After running the script and restarting Firefox:

1. Navigate to `about:policies`
2. You should see **ManualAppUpdateOnly: true** and **AppAutoUpdate: false** listed
3. No more background update checks or notification pop-ups
4. You can still update manually via Help > About Firefox

## Notes

- Requires `sudo` on macOS/Linux, Administrator on Windows
- On Linux/Windows, backs up any existing `policies.json` before overwriting
- Does not modify Firefox internals — uses the official policy mechanism
- Works on modern versions of Firefox (v60+)
- Safe to run multiple times (idempotent)

## References

- [Mozilla Policy Templates (macOS)](https://github.com/mozilla/policy-templates/blob/master/mac/README.md)
- [Mozilla Policy Templates (repo)](https://github.com/mozilla/policy-templates)
- [Firefox Admin Docs](https://firefox-admin-docs.mozilla.org/reference/policies/disableappupdate/)

## License

MIT