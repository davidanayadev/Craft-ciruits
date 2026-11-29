class_name NoticeCatalogData
extends Resource
## The severity of every notice of the HUD (spec 019), keyed by its
## translation key (R-019-02). What each severity does is NoticeRules.

## The four severities of spec 019 §3 (R-019-01).
enum Severity { FEEDBACK, INFO, SUCCESS, WARNING }

## Translation key of a notice → its severity (R-019-02).
@export var severities: Dictionary[StringName, NoticeCatalogData.Severity] = {}


## An unknown key → push_error and FEEDBACK: it is still shown and never
## enters the list (plan 019 D3).
func get_severity(key: StringName) -> NoticeCatalogData.Severity:
	if not severities.has(key):
		push_error("NoticeCatalogData: no severity for notice '%s'; add its row to notices.tres." % key)
		return Severity.FEEDBACK
	return severities[key]
