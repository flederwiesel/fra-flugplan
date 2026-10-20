#!/bin/bash

set -euo pipefail

readonly SCRIPTDIR=$(dirname "${BASH_SOURCE[0]}")

args=()
dirty=
skip=flights,visits,watchlist-notifications

for arg
do
	case "$arg" in
	--allow-dirty)
		allowdirty=true
		;;

	--current-branch)
		ref=$(git branch --show-current)
		;;

	--init-db)
		initdb=true
		;;

	--clone-db)
		clonedb=true
		;;

	--skip-tables=*)
		skip="${arg#*=}"
		;;

	--help)
		this=$(basename "$0")
		sed $'s/\\\\033/\033/g; s/\$this/'"$this"'/g' <<-"EOF"

			\033[1;37m$this\033[m [options] <domain>

			  Options:

			    --allow-dirty     Deploy working copy even with uncommited changes.

			    --current-branch  Use current branch name as remote dir rather than
			                      the current tag, which is the default.

			    --init-db         Initialise database from SQL definition.

			    --clone-db        Clone production database to current environment.

			    --skip-tables     Specify which tables NOT to clone.
			                      (default: flights,visits,watchlist-notifications)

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

if [[ ${initdb:-} == true ]]; then
	if [[ $domain == fra-flugplan ]]; then
		echo "Refusing to erase db on $domain." >&2
		exit 1
	fi
fi

if [[ ${clonedb:-} == true ]]; then
	if [[ $domain == fra-flugplan ]]; then
		echo "Cannot clone $domain db on itself." >&2
		exit 1
	fi

	if [[ ${initdb:-} == true ]]; then
		echo "--init-db and --clone-db are mutually exclusive." >&2
		exit 1
	fi
fi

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

dirs=(
	"$vault/$ref"
	"$root/var/log"
	"$root/var/run/fra-flugplan"
)

rsync=()

if [[ $domain != fra-flugplan.de ]]; then
	# Don't send mails from dev/qual environments
	dirs+=("$root/etc/mailtodisk")
	rsync+=(
		--filter='+ bin'
		--filter='+ bin/mailtodisk'
	)
fi

# Quote paths
readarray -t dirs < <(printf "%q\n" "${dirs[@]}")

ssh -T fra-flugplan.de <<-EOF
	mkdir -p -v ${dirs[@]}

	if [ -d '$root/etc/mailtodisk' ]; then
		chmod 0733 '$root/etc/mailtodisk'
	fi
	EOF

# If checked out under Windows, cygwin permissions are wrong, which
# may lead to permissions being wrong on the server.
rsync -av \
"${rsync[@]:-}" \
--delete \
--exclude="~*" \
--exclude="*~" \
--exclude="*.pdn" \
--filter="+ .config" \
--filter="+ .htaccess" \
--filter="+ api/" \
--filter="+ api/.htaccess" \
--filter="+ api/*.php" \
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
--filter="+ csp-report.php" \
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
--filter="+ sql/" \
--filter="+ sql/fra-flugplan.sql" \
--filter="+ user.php" \
--filter="- *" \
"$SCRIPTDIR/" fra-flugplan.de:"$vault/$ref/"

ssh -T fra-flugplan.de <<EOF
echo "$ref" > "$vault/target"
echo "$rev" > "$vault/$ref/git-rev"

cp "\$HOME/.config/fra-flugplan/.config" "$vault/$ref/.config"

if [[ $domain != fra-flugplan.de ]]; then
	rm -f "$root/fra-flugplan"
	ln -s "vault/fra-flugplan/$ref" "$root/fra-flugplan"
fi
EOF

# Initialise database from file or clone from prod system
db="${domain%.*}"

if [[ ${initdb:-}${clonedb:-} == true ]]; then
	# Always initialise from file, as we need all tables,
	# but --clone-db omits some of them.
	ssh -T fra-flugplan.de <<-EOF
	mariadb --defaults-file="\$HOME/.my-$db.cnf" "$db" < <(
		sed 's/\`fra-flugplan\`/\`'"$db"'\`/g' \
			"$vault/$ref/sql/fra-flugplan.sql"
	)
	EOF
fi

if [[ ${clonedb:-} == true ]]; then
	# Export original database, import a clone for testing.
	readarray -t ignore <<< "${skip//,/$'\n'}"

	ssh -T fra-flugplan.de <<-EOF
	sql="/tmp/$db.sql"

	trap "rm '/tmp/$db.sql'" EXIT

	mysqldump \
		--defaults-file="\$HOME/.my-fra-flugplan.cnf" \
		--set-charset \
		--default-character-set=utf8 \
		--order-by-primary \
		--create-options \
		--extended-insert \
		--no-autocommit \
		--comments \
		--net_buffer_length=256k \
		--databases fra-flugplan \
		${ignore[@]/#/--ignore-table=fra-flugplan.} |
	sed 's/\`fra-flugplan\`/\`'"$db"'\`/g' > "/tmp/$db.sql"

	mariadb --defaults-file="\$HOME/.my-$db.cnf" "$db" < "/tmp/$db.sql"
	EOF
fi

echo -e "\033[32mSUCCESS.\033[m"
