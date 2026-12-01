extends GutHookScript
## GUT pre-run hook (spec 010, plan D10; spec 020, plan D20): before any test,
## SaveManager gets a save store in memory and a quit action that does not
## quit, and GameManager gets device settings on a test file, so no test ever
## touches the real saves or settings or closes the runner.


func run() -> void:
	SaveTestSupport.reset()
	SettingsTestSupport.reset()
