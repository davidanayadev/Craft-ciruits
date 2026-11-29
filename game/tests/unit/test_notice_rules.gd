extends GutTest
## NoticeRules (spec 019): what each severity does with a notice, the table of
## spec §3. Covers R-019-01, R-019-03, R-019-04 and R-019-09 (the rule).

const Severity := NoticeCatalogData.Severity


func test_r_019_01_four_severities() -> void:
	assert_eq(Severity.size(), 4, "four severities")
	for severity_name: String in ["FEEDBACK", "INFO", "SUCCESS", "WARNING"]:
		assert_true(Severity.has(severity_name), "%s exists" % severity_name)


func test_r_019_03_list_takes_info_success_warning() -> void:
	assert_false(NoticeRules.goes_to_list(Severity.FEEDBACK), "FEEDBACK never in the list")
	assert_true(NoticeRules.goes_to_list(Severity.INFO), "INFO")
	assert_true(NoticeRules.goes_to_list(Severity.SUCCESS), "SUCCESS")
	assert_true(NoticeRules.goes_to_list(Severity.WARNING), "WARNING")


func test_r_019_04_toast_for_feedback_success_warning() -> void:
	assert_true(NoticeRules.shows_toast(Severity.FEEDBACK, false), "FEEDBACK")
	assert_false(NoticeRules.shows_toast(Severity.INFO, false), "INFO never as a toast")
	assert_true(NoticeRules.shows_toast(Severity.SUCCESS, false), "SUCCESS")
	assert_true(NoticeRules.shows_toast(Severity.WARNING, false), "WARNING")


func test_r_019_09_list_on_screen_silences_facts_only() -> void:
	assert_true(NoticeRules.shows_toast(Severity.FEEDBACK, true), "FEEDBACK still shows")
	assert_false(NoticeRules.shows_toast(Severity.INFO, true), "INFO")
	assert_false(NoticeRules.shows_toast(Severity.SUCCESS, true), "SUCCESS is in the list on screen")
	assert_false(NoticeRules.shows_toast(Severity.WARNING, true), "WARNING is in the list on screen")
