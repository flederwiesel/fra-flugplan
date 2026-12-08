query fra-flugplan < "$PRJDIR/sql/data/specials.sql"

test_1_html_list() {
	browse "$url?page=specials" \
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=json
test_11_http_405() {
	browse "$url/api/watchlist/shared" \
		--request PUT |
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=json
test_12_http_400_post_scrambled() {
	browse "$url/api/watchlist/shared" \
		--request POST \
		--data '{"reg":"D-AIRY}' |
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=json
test_13_http_400_post_missing_reg() {
	browse "$url/api/watchlist/shared" \
		--request POST \
		--data '{}' |
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=json
test_14_http_400_post_empty_reg() {
	browse "$url/api/watchlist/shared" \
		--request POST \
		--data '{"reg":"","comment":"Die Maus","evidence":"none"}' |
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=json
test_15_http_400_post_missing_comment() {
	browse "$url/api/watchlist/shared" \
		--request POST \
		--data '{"reg":"D-AIRY","evidence":"none"}' |
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=json
test_16_http_400_post_empty_comment() {
	browse "$url/api/watchlist/shared" \
		--request POST \
		--data '{"reg":"D-AIRY","comment":"","evidence":"none"}' |
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=json
test_17_http_400_post_missing_evidence() {
	browse "$url/api/watchlist/shared" \
		--request POST \
		--data '{"reg":"D-AIRY","comment":"Die Maus"}' |
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=json
test_18_http_400_post_empty_evidence() {
	browse "$url/api/watchlist/shared" \
		--request POST \
		--data '{"reg":"D-AIRY","comment":"Die Maus","evidence":""}' |
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=json
test_19_http_400_patch_missing_prev() {
	browse "$url/api/watchlist/shared" \
		--request PATCH \
		--data '{"reg":"D-AIRY","comment":"Die Maus","evidence":"none"}' |
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=json
test_20_http_400_patch_empty_prev() {
	browse "$url/api/watchlist/shared" \
		--request PATCH \
		--data '{"prev":"","reg":"D-AIRY","comment":"Die Maus","evidence":"none"}' |
	sed 's/"ref":"[^"]*"/"ref":"0"/g'
}

# @fileext=txt
# @mailto=flugplan-admin@example.com
test_21_http_post() {
	browse "$url/api/watchlist/shared" \
		--include \
		--request POST \
		--data '{"reg":"D-AIRY","comment":"Die Maus","evidence":"none"}' |
	sed '1!d; s/\r//g' # Remove \r from header field(s)
}

# @fileext=txt
# @mailto=flugplan-admin@example.com
test_22_http_patch() {
	browse "$url/api/watchlist/shared" \
		--include \
		--request PATCH \
		--data '{"prev": "D-AIRY", "reg":"D-AIRY","comment":"Die Maus","evidence":"none"}' |
	sed '1!d; s/\r//g'
}

# @fileext=txt
# @mailto=flugplan-admin@example.com
test_23_http_delete() {
	browse "$url/api/watchlist/shared" \
		--include \
		--request DELETE \
		--data '{"reg":"D-AIRY","evidence":"none"}' |
	sed '1!d; s/\r//g'
}

# @fileext=txt
test_24_http_get() {
	browse "$url/api/watchlist/shared"
}
