#!/usr/bin/env bash

GREEN='\e[32m'
NC='\e[0m'

# Install Docker & Docker-Compose
if ! command -v docker &>/dev/null; then
	echo -e "\n${GREEN}Installing Docker...${NC}"
	for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do sudo apt -qq remove $pkg; done
	curl -fsSL https://get.docker.com -o get-docker.sh
	sudo sh get-docker.sh
	rm ./get-docker.sh
	sudo usermod -aG docker "$USER"
	sudo systemctl enable docker.service
	sudo systemctl enable containerd.service
fi

# The docker group only applies from the next login, so run Portainer's setup under it with sg.
# (newgrp would open an interactive shell and leave this script without the group.)
sg docker -c ~/dotfiles/scripts/install-portainer.sh
