#!/usr/bin/env bash

#################
#  Pop OS Specific Setup  #
#################

GREEN='\e[32m'
NC='\e[0m'

config_folder=~/dotfiles/config

echo -e "\n${GREEN}Allowing superkxt to use the serial port (restart required)...${NC}"
sudo usermod -a -G dialout "$USER"

# Chrome registers itself as the default browser on install, restore Firefox.
mimeapps="$HOME/.config/cosmic-mimeapps.list"
if [ -f "$mimeapps" ] && command -v firefox &>/dev/null; then
	echo -e "\n${GREEN}Setting Firefox as the default browser...${NC}"
	for mime in text/html application/xhtml+xml x-scheme-handler/http x-scheme-handler/https; do
		sed -i "s|^${mime}=.*|${mime}=firefox.desktop|" "$mimeapps"
	done
	xdg-settings set default-web-browser firefox.desktop
	echo "Default browser: $(xdg-mime query default x-scheme-handler/http)"
fi

if command -v firefox &>/dev/null; then
	echo -e "\n${GREEN}Making Firefox follow the system theme...${NC}"
	~/dotfiles/scripts/setup-firefox-theme.sh
fi

echo -e "\n${GREEN}Setting Up Pop Launcher Plugins...${NC}"
mkdir -p ~/.local/share/pop-launcher/plugins/web
echo '( rules: [ ( matches: ["www"], queries: [(name: "Open Website", query: "http://")] ), ] )' >~/.local/share/pop-launcher/plugins/web/config.ron
ln -sfT ~/dotfiles/config/pop-launcher/code-plugin ~/.local/share/pop-launcher/plugins/code-plugin

~/dotfiles/scripts/install-tela-icons.sh

echo -e "\n${GREEN}Copying Wallpaper...${NC}"
cp ~/dotfiles/wallpapers/wavey-rainbow.jpg ~/wavey-rainbow.jpg

echo -e "\n${GREEN}Setting Up Cosmic Config...${NC}"
# ! Use the following commands to update the cosmic config in the repo
# cp -rT ~/.config/cosmic/ ~/dotfiles/config/cosmic/
# rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicPortal
# rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicStore
# rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicPlayer
# rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicAppList
# rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicSettingsDaemon
# rm -f  ~/dotfiles/config/cosmic/com.system76.CosmicSettings.Wallpaper/v1/recent-folders
# The first login writes a full default theme (v2) and per-mode wallpapers. Those
# defaults would shadow every setting the repo keeps only in v1 (COSMIC falls back
# to v1 for keys missing from v2), so clear them before copying the repo's config.
rm -rf ~/.config/cosmic/com.system76.CosmicTheme.{Light,Dark}{,.Builder} \
	~/.config/cosmic/com.system76.CosmicBackground.{Light,Dark}
cp -rT "$config_folder"/cosmic/ ~/.config/cosmic/
