#!/usr/bin/env bash

#################
# Make Firefox follow the desktop (COSMIC/GTK) theme
#################

# Firefox Sync carries the active theme between devices, so a synced theme
# (e.g. Spark) replaces "System theme — auto" on a new install. Turn off syncing
# of the theme for every profile, including ones created later. Policies can't
# set services.* prefs, so this goes in a default-prefs file instead.
firefox_dir=/usr/lib/firefox
if [ -d "$firefox_dir/defaults/pref" ]; then
	echo 'pref("services.sync.prefs.sync.extensions.activeThemeID", false);' |
		sudo tee "$firefox_dir/defaults/pref/dotfiles-theme.js" >/dev/null
fi

# Switch existing profiles back to the system theme. Firefox keeps the active
# theme in extensions.json, so the pref alone isn't enough; edit it while closed.
system_theme=default-theme@mozilla.org
for profiles in ~/.config/mozilla/firefox ~/.mozilla/firefox; do
	for profile in "$profiles"/*/; do
		[ -f "$profile/extensions.json" ] || continue
		# Firefox leaves its lock behind on exit; it points to "<ip>:+<pid>",
		# so the profile is only in use if that process is still alive.
		lock_pid="$(readlink "$profile/lock" 2>/dev/null)"
		lock_pid="${lock_pid##*+}"
		if [ -n "$lock_pid" ] && kill -0 "$lock_pid" 2>/dev/null; then
			echo "Firefox is running with $(basename "$profile"); close it and rerun to switch its theme"
			continue
		fi
		python3 -I - "$profile/extensions.json" "$system_theme" <<-'EOF'
			import json, sys
			path, theme = sys.argv[1], sys.argv[2]
			with open(path) as f:
			    data = json.load(f)
			themes = [a for a in data["addons"] if a.get("type") == "theme"]
			if any(a["id"] == theme for a in themes):
			    for a in themes:
			        a["active"] = a["id"] == theme
			        a["userDisabled"] = a["id"] != theme
			    with open(path, "w") as f:
			        json.dump(data, f)
		EOF
		sed -i "s|^user_pref(\"extensions.activeThemeID\", .*|user_pref(\"extensions.activeThemeID\", \"$system_theme\");|" "$profile/prefs.js" 2>/dev/null
		# Cached add-on state; Firefox rebuilds it from extensions.json
		rm -f "$profile/addonStartup.json.lz4"
	done
done
