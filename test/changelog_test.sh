#!/usr/bin/env sh

. "$(dirname "$0")/test_helper.sh"

setUp() {
	reset_test_state
	PASSS_TESTING=1 . ./passs.sh
}

commit() {
	COMMIT_TIME=$((${COMMIT_TIME:-1800000000} - 3600))
	printf '@%s\t%s\t%s\n' "$1" "$COMMIT_TIME" "$2"
	shift 2
	for change in "$@"; do
		printf '%s\n' "$change"
	done
}

items() {
	TEST_OUTPUT="$(changelog_history_items | sort)"
}

test_changelog_history_items_lists_added_changed_and_removed_entries() {
	items <<EOF
$(commit 2026-11 'Add given password for foo.com/bar to store.' "$(printf 'A\tfoo.com/bar.gpg')")
$(commit 2026-11 'Edit password for foo.com/baz using vim.' "$(printf 'M\tfoo.com/baz.gpg')")
$(commit 2026-12 'Remove foo.com/qux from store.' "$(printf 'D\tfoo.com/qux.gpg')")
EOF
	assert_output "$(printf '2026-11\tAdded\tfoo.com/bar\n2026-11\tChanged\tfoo.com/baz\n2026-12\tRemoved\tfoo.com/qux')"
}

test_changelog_history_items_skips_renames() {
	items <<EOF
$(commit 2026-11 'Rename foo.com/bar to foo.com/baz.' "$(printf 'R100\tfoo.com/bar.gpg\tfoo.com/baz.gpg')")
EOF
	assert_output ""
}

test_changelog_history_items_lists_hand_written_subjects_as_changed() {
	items <<EOF
$(commit 2026-11 'Local edits' "$(printf 'A\tfoo.com/bar.gpg')")
EOF
	assert_output "$(printf '2026-11\tAdded\tfoo.com/bar\n2026-11\tChanged\tLocal edits')"
}

test_changelog_history_items_lists_only_the_subject_of_a_large_commit() {
	changelog_bulk_limit() { echo 1; }
	register_stub changelog_bulk_limit
	items <<EOF
$(commit 2026-11 'Move everything' "$(printf 'A\tfoo.com/bar.gpg')" "$(printf 'A\tfoo.com/baz.gpg')")
EOF
	assert_output "$(printf '2026-11\tChanged\tMove everything')"
}

test_changelog_history_items_lists_only_the_subjects_of_a_large_session() {
	changelog_bulk_limit() { echo 1; }
	register_stub changelog_bulk_limit
	items <<EOF
$(printf '@2026-11\t1800000060\tLocal edits\nA\tfoo.com/bar.gpg\n@2026-11\t1800000000\tAdd given password for foo.com/baz to store.\nA\tfoo.com/baz.gpg')
EOF
	assert_output "$(printf '2026-11\tChanged\tLocal edits')"
}

test_changelog_history_items_keeps_sessions_apart_by_their_gap() {
	changelog_bulk_limit() { echo 1; }
	register_stub changelog_bulk_limit
	items <<EOF
$(printf '@2026-11\t1800003600\tAdd given password for foo.com/bar to store.\nA\tfoo.com/bar.gpg\n@2026-11\t1800000000\tAdd given password for foo.com/baz to store.\nA\tfoo.com/baz.gpg')
EOF
	assert_output "$(printf '2026-11\tAdded\tfoo.com/bar\n2026-11\tAdded\tfoo.com/baz')"
}

test_changelog_history_items_lists_only_the_subject_of_a_lint_commit() {
	items <<EOF
$(commit 2026-11 'Apply linter fixes' "$(printf 'M\tfoo.com/bar.gpg')")
EOF
	assert_output "$(printf '2026-11\tChanged\tApply linter fixes')"
}

test_changelog_history_items_skips_reencryption() {
	items <<EOF
$(commit 2026-11 'Reencrypt password store using new GPG id foo.' "$(printf 'M\tfoo.com/bar.gpg')")
EOF
	assert_output ""
}

test_changelog_history_items_skips_vault_and_other_files() {
	items <<EOF
$(commit 2026-11 'Update vault' "$(printf 'M\t.vault.enc')" "$(printf 'A\tvault/foo.com/bar.gpg')")
EOF
	assert_output ""
}

test_changelog_render_writes_months_newest_first_and_kinds_in_order() {
	run_with_output changelog_render <<EOF
$(printf '2026-11\tRemoved\tfoo.com/qux\n2026-12\tAdded\tfoo.com/bar\n2026-11\tAdded\tfoo.com/baz\n2026-11\tAdded\tbar.com/foo')
EOF
	assert_output "$(printf '%s\n' '# Changelog' '' 'Generated from the commit history of this store, newest month first.' '' '## 2026-12' '' '### Added' '' '- foo.com/bar' '' '## 2026-11' '' '### Added' '' '- bar.com/foo' '- foo.com/baz' '' '### Removed' '' '- foo.com/qux')"
}

test_changelog_file_items_reads_back_what_changelog_render_writes() {
	stub_store_in_tmpdir store
	printf '2026-12\tAdded\tfoo.com/bar\n2026-11\tChanged\tLocal edits\n' | changelog_render >"$(changelog_path)"
	run_with_output changelog_file_items
	assert_output "$(printf '2026-12\tAdded\tfoo.com/bar\n2026-11\tChanged\tLocal edits')"
}

test_changelog_merges_new_history_into_the_file() {
	stub_store_in_tmpdir store
	printf '2026-11\tAdded\tfoo.com/bar\n' | changelog_render >"$(changelog_path)"
	changelog_history() { commit 2026-11 'Add given password for foo.com/baz to store.' "$(printf 'A\tfoo.com/baz.gpg')"; }
	register_stub changelog_history
	run changelog
	assert_success
	assertEquals "$(printf '2026-11\tAdded\tfoo.com/bar\n2026-11\tAdded\tfoo.com/baz')" "$(changelog_file_items)"
}

test_changelog_rerun_adds_nothing_twice() {
	stub_store_in_tmpdir store
	changelog_history() { commit 2026-11 'Add given password for foo.com/baz to store.' "$(printf 'A\tfoo.com/baz.gpg')"; }
	register_stub changelog_history
	changelog
	first="$(cat "$(changelog_path)")"
	run changelog
	assert_success
	assertEquals "$first" "$(cat "$(changelog_path)")"
}

test_passs_main_changelog_routes_to_changelog() {
	stub_recording changelog
	run passs_main changelog
	assert_success
	assert_calls "changelog "
}

. "$(command -v shunit2 || echo /usr/share/shunit2/shunit2)"
