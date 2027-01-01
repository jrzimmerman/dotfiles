# Restore the daily upstream sync

These files are a snapshot of a per-user macOS LaunchAgent and its script. The
agent runs at 7:00 AM local time and supplies the three checkout paths and
upstream URLs through `SYNC_LIST`; the script's fallback list alone does not
include muse-gadget-sdk. It fetches public upstreams and fast-forwards local
`main` when safe; it never pushes. Firstmate's `projects` and `data` paths are
protected from updates. A blocked checkout may trigger an Infinitary note.

On a new Mac, review and merge this baseline with any existing configuration;
do not overwrite an existing job without reviewing it. In particular:

1. Ensure Git, the three checkouts and Infinitary are available. The note command
   defaults to the installed Infinitary app; check that path in the script.
2. Place the script at the intended kept directory and make it executable. Place
   the plist in `~/Library/LaunchAgents/` under its existing filename.
3. Edit the plist's absolute paths for the new account: the script argument,
   working directory, both log paths, and all three checkout paths in
   `SYNC_LIST`. Preserve the upstream URLs and firstmate's `projects data`
   protection. Create the working directory before loading the job. The script
   creates its own `state` directory; logs and state are not backed up here.
4. Validate the edited plist with `plutil -lint`, then load it for the logged-in
   user with `launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/local.upstream-sync.plist`.
   If a job with that label is already loaded, inspect it before making changes;
   do not load a duplicate. Check the log after the scheduled run.

A manually restored LaunchAgent may not appear as an Infinitary managed kept
job. Unload it with `launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/local.upstream-sync.plist`
before removing or replacing it. Do not restore the old log or state files.
