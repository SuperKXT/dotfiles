#!/usr/bin/env bash

# WhatsApp MCP for Claude Code (github.com/verygoodplugins/whatsapp-mcp): a Go bridge signs in to your
# personal account as a linked device and keeps messages in SQLite, and a Python MCP server reads them and
# sends messages through the bridge. Unofficial: WhatsApp's terms don't allow it, so heavy sending risks a ban.
# Rerun this script to link WhatsApp again, if the phone unlinks it. To update: git pull, then rebuild the bridge.

GREEN='\e[32m'
NC='\e[0m'

# mise (go, uv) and Claude Code, when run on its own rather than from install-wsl.sh
export PATH="$HOME/.local/share/mise/shims:$HOME/.local/bin:$PATH"

if ! command -v claude &>/dev/null; then
	echo "Skipping WhatsApp MCP: Claude Code isn't installed"
	exit 0
fi

whatsapp_mcp_dir="$HOME/.local/share/whatsapp-mcp/source"
whatsapp_bridge_dir="$whatsapp_mcp_dir/whatsapp-bridge"
# The port set in config/systemd/whatsapp-bridge.service
whatsapp_api_url="http://localhost:8790/api"

if [ ! -x "$whatsapp_bridge_dir/whatsapp-bridge" ]; then
	echo -e "\n${GREEN}Installing WhatsApp MCP...${NC}"
	# main, not the latest release: linking through the bridge's API is newer than the release
	[ -d "$whatsapp_mcp_dir" ] || git clone -q https://github.com/verygoodplugins/whatsapp-mcp.git "$whatsapp_mcp_dir"
	(cd "$whatsapp_bridge_dir" && go build -o whatsapp-bridge .) || echo "Failed to build the WhatsApp bridge"
fi

if [ -x "$whatsapp_bridge_dir/whatsapp-bridge" ]; then
	if ! claude mcp get whatsapp &>/dev/null; then
		# The full path to uv, since Claude Desktop and editors may start without mise on PATH
		claude mcp add --scope user whatsapp -e WHATSAPP_API_URL="$whatsapp_api_url" -- "$HOME/.local/share/mise/shims/uv" --directory "$whatsapp_mcp_dir/whatsapp-mcp-server" run main.py
	fi

	# Keep the bridge running, so Claude can read new messages and send. WSL may run without systemd
	if systemctl --user show-environment &>/dev/null; then
		whatsapp_unit=~/.config/systemd/user/whatsapp-bridge.service
		# enable --now leaves a running bridge alone, so restart it when the unit changed
		cmp -s ~/dotfiles/config/systemd/whatsapp-bridge.service "$whatsapp_unit" || whatsapp_unit_changed=true
		install -Dm644 ~/dotfiles/config/systemd/whatsapp-bridge.service "$whatsapp_unit"
		systemctl --user daemon-reload
		systemctl --user enable --now whatsapp-bridge.service
		[ -n "${whatsapp_unit_changed:-}" ] && systemctl --user restart whatsapp-bridge.service
	else
		echo "No systemd user session: start the WhatsApp bridge, and link your phone, with: cd $whatsapp_bridge_dir && WHATSAPP_BRIDGE_PORT=8790 ./whatsapp-bridge"
	fi
fi

# Link the phone if needed: the bridge's API reports whether it's linked, and the current QR code if not.
# Its API needs the token the bridge writes on first start
whatsapp_token_file="$whatsapp_bridge_dir/store/.bridge-token"
whatsapp_api() {
	curl -sf -H "Authorization: Bearer $(cat "$whatsapp_token_file" 2>/dev/null)" "$whatsapp_api_url/connection$1" "${@:2}"
}
# The token is written a moment before the API starts listening, so wait for an answer
whatsapp_status=""
for _ in {1..20}; do
	[ -s "$whatsapp_token_file" ] && whatsapp_status=$(whatsapp_api) && [ -n "$whatsapp_status" ] && break
	sleep 1
done
if [ -n "$whatsapp_status" ] && [ "$(jq -r .paired <<<"$whatsapp_status")" != true ]; then
	echo -e "\n${GREEN}Linking WhatsApp...${NC}"
	whatsapp_qr=""
	whatsapp_deadline=$((SECONDS + 300))
	while [ "$SECONDS" -lt "$whatsapp_deadline" ]; do
		whatsapp_status=$(whatsapp_api)
		[ "$(jq -r .paired <<<"$whatsapp_status")" = true ] && break
		case "$(jq -r .state <<<"$whatsapp_status")" in
		outdated)
			echo "WhatsApp rejected this version of the bridge; update it, then rerun scripts/install-whatsapp-mcp.sh"
			break
			;;
		# The QR codes ran out, or linking failed: ask for new ones
		error | logged_out | disconnected) whatsapp_api /reconnect -X POST >/dev/null ;;
		esac
		whatsapp_new_qr=$(jq -r '.qrCode // empty' <<<"$whatsapp_status")
		if [ -n "$whatsapp_new_qr" ] && [ "$whatsapp_new_qr" != "$whatsapp_qr" ]; then
			whatsapp_qr=$whatsapp_new_qr
			echo -e "\nOn your phone, open WhatsApp > Settings > Linked devices > Link a device, and scan this code:"
			qrencode -t ansiutf8 "$whatsapp_qr"
		fi
		sleep 2
	done
	if [ "$(jq -r .paired <<<"$whatsapp_status")" = true ]; then
		echo "WhatsApp is linked; your recent messages will sync over the next few minutes"
	else
		echo "WhatsApp isn't linked; rerun scripts/install-whatsapp-mcp.sh to try again"
	fi
fi
