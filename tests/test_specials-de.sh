query fra-flugplan < "$PRJDIR/sql/data/specials.sql"

test_1_html_list() {
	browse "$url?page=specials&lang=de" \
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}
