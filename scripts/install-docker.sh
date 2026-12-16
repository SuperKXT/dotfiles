#!/usr/bin/env bash

GREEN='\e[32m'
RED='\e[31m'
NC='\e[0m'

# Install Docker & Docker-Compose
if ! command -v docker &>/dev/null; then
	echo -e "\n${GREEN}Installing Docker...${NC}"
	for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do sudo apt-get -qq -y remove $pkg; done

	# Add Docker's apt repo by hand: get.docker.com doesn't know Ubuntu derivatives like Pop!_OS and picks Debian's repo for them
	. /etc/os-release
	if [ -n "$UBUNTU_CODENAME" ]; then
		repo_distro=ubuntu repo_suite=$UBUNTU_CODENAME
	else
		repo_distro=debian repo_suite=$VERSION_CODENAME
	fi
	sudo rm -f /etc/apt/sources.list.d/docker.list
	sudo install -m 0755 -d /etc/apt/keyrings
	sudo curl -fsSL "https://download.docker.com/linux/$repo_distro/gpg" -o /etc/apt/keyrings/docker.asc
	sudo chmod a+r /etc/apt/keyrings/docker.asc
	sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<-SOURCES
		Types: deb
		URIs: https://download.docker.com/linux/$repo_distro
		Suites: $repo_suite
		Components: stable
		Architectures: $(dpkg --print-architecture)
		Signed-By: /etc/apt/keyrings/docker.asc
	SOURCES

	sudo apt-get -qq update
	if ! sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin; then
		echo -e "${RED}Docker install failed.${NC}"
		exit 1
	fi
	sudo usermod -aG docker "$USER"
	sudo systemctl enable --now docker.service containerd.service
	echo -e "${GREEN}Log out and back in (or run 'newgrp docker') to use docker without sudo.${NC}"
fi

# The docker group only applies from the next login, so run Portainer's setup under it with sg.
# (newgrp would open an interactive shell and leave this script without the group.)
sg docker -c ~/dotfiles/scripts/install-portainer.sh
