#!/usr/bin/env bash

cp -rT ~/.config/cosmic/ ~/dotfiles/config/cosmic/
rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicPortal
rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicStore
rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicPlayer
rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicAppList
rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicSettingsDaemon
rm -f  ~/dotfiles/config/cosmic/com.system76.CosmicSettings.Wallpaper/v1/recent-folders
# Theme bundles are COSMIC Settings' own saved copies, not config
rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicThemeBundle.*
# cosmic-bg seeds the per-mode wallpapers from com.system76.CosmicBackground
rm -rf ~/dotfiles/config/cosmic/com.system76.CosmicBackground.{Light,Dark}
