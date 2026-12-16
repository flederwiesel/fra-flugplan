#!/bin/bash

set -euo pipefail

readonly SCRIPTDIR=$(dirname "${BASH_SOURCE[0]}")

args=()
dirty=

for arg
do
	case "$arg" in
	--allow-dirty)
		allowdirty=true
		;;

	--current-branch)
		ref=$(git branch --show-current)
		;;

	--help)
		this=$(basename "$0")
		sed $'s/\\\\033/\033/g; s/\$this/'"$this"'/g' <<-"EOF"

		\033[1;37m$this\033[m [--current-branch] [--help] <domain>

		  Arguments:

		    --allow-dirty     Deploy working copy even with uncommited changes.

		    --current-branch  Use current branch name as remote dir rather than
		                      the current tag, which is the default.

		    --help            Show this message.

			EOF
		exit
		;;

	*)
		args+=("$arg")
		;;
	esac
done

set -- "${args[@]}"

domain="${1:-}"

[[ $domain =~ ((dev|qual)\.)?fra-flugplan\.de ]] ||
{
	cat <<-'EOF' >&2

		Domain must be one of

		  * dev.fra-flugplan.de
		  * qual.fra-flugplan.de
		  * fra-flugplan.de

		EOF
	exit 2
}

readonly root="httpdocs/$domain"
readonly vault="$root/vault/fra-flugplan"

git -C "$SCRIPTDIR" diff-index --quiet HEAD -- ||
{
	[[ ${allowdirty:-} == true ]] ||
	{
		echo "Working copy is dirty. Aborting." >&2
		exit 1
	}

	dirty=' (dirty)'
}

git submodule update --init

if [ -z "${ref:-}" ]; then
	if ! ref=$(git -C "$SCRIPTDIR" describe --tags --exact-match); then
		echo "Cannot determine tag." >&2
		exit 1
	fi
fi

rev=$(
	git -C "$SCRIPTDIR" log -1 \
		--no-show-signature --pretty="Version $ref@%h %cd$dirty"
)

# If checked out under Windows, cygwin permissions are wrong, which
# may lead to permissions being wrong on the server.

ssh fra-flugplan.de "rm -rf '$vault/$ref'"
ssh fra-flugplan.de "mkdir -p '$vault/$ref' '$root/var/log' '$root/var/run/fra-flugplan'"
rsync -av \
--exclude="~*" \
--exclude="*~" \
--exclude="*.pdn" \
--filter="+ .config" \
--filter="+ .htaccess" \
--filter="+ apple-touch-icon.png" \
--filter="+ classes/" \
--filter="+ classes/*" \
--filter="+ content/" \
--filter="+ content/*" \
--filter="+ content/img/de" \
--filter="+ content/img/de/*" \
--filter="+ content/img/en" \
--filter="+ content/img/en/*" \
--filter="+ content/language/*" \
--filter="+ css/" \
--filter="+ css/*" \
--filter="+ css/ie/*" \
--filter="+ error.css" \
--filter="+ error.php" \
--filter="+ favicon.*" \
--filter="+ forms/" \
--filter="+ forms/*" \
--filter="+ getflights.*" \
--filter="+ git-rev" \
--filter="+ img/" \
--filter="- img/src" \
--filter="+ img/**" \
--filter="+ index.php" \
--filter="+ lib/" \
--filter="+ lib/Mobile-Detect/" \
--filter="+ lib/Mobile-Detect/src/" \
--filter="+ lib/Mobile-Detect/src/MobileDetect.php" \
--filter="+ lib/flag-icons/" \
--filter="+ lib/flag-icons/css/" \
--filter="+ lib/flag-icons/css/*.min.css" \
--filter="+ lib/flag-icons/flags/" \
--filter="+ lib/flag-icons/flags/4x3/" \
--filter="+ lib/flag-icons/flags/4x3/*" \
--filter="- lib/***" \
--filter="+ nav.php" \
--filter="+ photodb.php" \
--filter="+ robots.txt" \
--filter="+ script/" \
--filter="- script/get-jquery-ui.sh" \
--filter="- script/jquery-ui-ThemeParams.json" \
--filter="+ script/*" \
--filter="+ script/jquery*/***" \
--filter="+ user.php" \
--filter="- *" \
"$SCRIPTDIR/" fra-flugplan.de:"$vault/$ref/"

ssh fra-flugplan.de <<EOF
echo "$ref" > "$vault/target"
echo "$rev" > "$vault/$ref/git-rev"

cp "\$HOME/.config/fra-flugplan/.config" "$vault/$ref/.config"

if [[ $domain != fra-flugplan.de ]]; then
	rm -f "$root/fra-flugplan"
	ln -s "vault/fra-flugplan/$ref" "$root/fra-flugplan"
fi
EOF

echo -e "\033[32mSUCCESS.\033[m"
