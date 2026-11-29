class_name NoticeRules
extends RefCounted
## What each notice severity does (spec 019 §3): whether it enters the game
## menu list and whether it shows as a toast. The enum lives in the data layer
## (plan 019 D2).


## INFO, SUCCESS and WARNING (R-019-03).
static func goes_to_list(severity: NoticeCatalogData.Severity) -> bool:
	return severity != NoticeCatalogData.Severity.FEEDBACK


## FEEDBACK always; SUCCESS and WARNING unless the list is on screen
## (R-019-04, R-019-09); INFO never.
static func shows_toast(severity: NoticeCatalogData.Severity, list_on_screen: bool) -> bool:
	match severity:
		NoticeCatalogData.Severity.FEEDBACK:
			return true
		NoticeCatalogData.Severity.SUCCESS, NoticeCatalogData.Severity.WARNING:
			return not list_on_screen
		_:
			return false
