# Tareas 019 — Avisos con prioridad y toasts

> Orden de ejecución. Cada tarea deja el proyecto compilando y los tests en verde. Marcar `[x]` al terminar.

- [x] **T-019-01** Verificar en la documentación de Godot 4.7.2 y con un `.tres` de prueba desechable: (a) que un
  `@export var x: Dictionary[StringName, <Enum>]` y `Dictionary[<Enum>, Resource]` se editan y se serializan en `.tres`;
  (b) que `Array == Array` compara por valor (`[1, "a"] == [1, "a"]`). Anotar el resultado en el plan §5 (D4) y §7 (P7);
  si (a) falla, aplicar el fallback `Dictionary[StringName, int]` / `Dictionary[int, ToastStyleData]` con validación.
  Cubre: R-019-02 (forma de los datos). Verifica: nota en el plan.
- [x] **T-019-02** Test primero y después `NoticeCatalogData` (enum `Severity`, `get_severity`) y
  `resources/ui/notices.tres` con las 13 claves de plan §4; clave desconocida → `push_error` y `FEEDBACK` (D3). Cubre:
  R-019-01, R-019-02. Verifica: `unit/test_notice_catalog_data.gd`.
- [x] **T-019-03** Test primero y después `NoticeRules` (`scripts/systems/notice_rules.gd`): `goes_to_list`,
  `shows_toast`, con el enum de datos (D2). Cubre: R-019-01, R-019-03, R-019-04, R-019-09. Verifica:
  `unit/test_notice_rules.gd`.
- [x] **T-019-04** Test primero y después `ToastEntry` y `ToastQueue` con las reglas de D4 (tope, cola, prioridad de
  `WARNING`, fusión con visibles y en espera, reinicio del tiempo, subida con la duración entera, `clear`, entradas
  inválidas). Cubre: R-019-06, R-019-07. Verifica: `unit/test_toast_queue.gd`.
- [x] **T-019-05** Datos y recursos de presentación: `ToastStyleData`, `ToastConfigData` (`get_style`, `width`,
  `separation`, `font_size`), con su test primero en `unit/test_toast_config_data.gd`,
  `resources/ui/toasts.tres` (plan §4), `resources/ui/alert_fill.tres` sacado de `hud.tscn` con `Hud.low_battery_fill`
  apuntando a él (D8; `test_r_015_43_*` siguen en verde), los tres SVG (D9) con sus filas en `CREDITS.md`, y las claves
  `TOAST_REPEAT`, `NOTICE_SEVERITY_FEEDBACK`, `NOTICE_SEVERITY_SUCCESS`, `NOTICE_SEVERITY_WARNING` en `strings.csv`
  (ES + EN). Cubre: R-019-05, R-019-12. Verifica: `test_r_019_05_every_toast_severity_has_a_style`,
  `test_r_019_05_warning_uses_low_battery_colour`, `test_r_018_06_icons_credited` ampliado,
  `test_r_019_12_keys_have_es_and_en`.
- [x] **T-019-06** Test primero y después `ToastView` y `ToastStack` (escenas, D5, D6, D13): vistas creadas una vez,
  pintado desde la cola, ancho, separación y tamaño de letra de `config`, `advance` y `_process` solo con toasts, "×N",
  icono con nombre de accesibilidad, retraducción de texto, contador y nombre de accesibilidad, `mouse_filter = IGNORE`
  en todo. Cubre: R-019-04, R-019-05, R-019-06, R-019-07, R-019-08, R-019-12. Verifica:
  `unit/test_toast_view.gd`, `unit/test_toast_stack.gd`.
- [x] **T-019-07** `NoticeLog.is_reading()` (test primero). Cubre: R-019-09. Verifica:
  `unit/test_notice_log.gd::test_r_019_09_is_reading`.
- [x] **T-019-08** `Hud`: `notice_catalog` exportado y asignado en `hud.tscn`, `show_notice` enruta por severidad (D1),
  los hechos del robot pasan por `show_notice`, `clear_toasts()`, `%ToastStack` en el sitio de `%MessageLabel` y se
  borran `%MessageLabel`, `%MessageTimer` y su manejador. En la misma tarea, para que la suite siga en verde:
  `tests/support/toast_test_support.gd` y la migración de los tests de D14 (`test_hud.gd`, `test_main_scene.gd`,
  `test_save_triggers.gd`, `test_structure_use_flow.gd`), más los tests nuevos de `test_hud.gd`. Cubre: R-019-02,
  R-019-03, R-019-04, R-019-07, R-019-09, R-019-11 (parte del `Hud`). Verifica: `unit/test_hud.gd` y la suite entera
  con `godot-runner`.
- [x] **T-019-09** `main.gd`: `clear_toasts()` en `_on_player_died` (jugador local) y en `_on_travel_started` con una
  zona ya cargada (D12). Tests de integración de R-019-08 a R-019-11 y `test_r_019_04_full_stack_covers_no_control`. Cubre: R-019-08, R-019-09, R-019-10, R-019-11.
  Verifica: `integration/test_main_scene.gd`, `test_hud_attack_input.gd`, `test_game_menu_flow.gd`,
  `test_hud_notices.gd` con `godot-runner`.
- [x] **T-019-10** Pruebas manuales M1 (PC) y M2 (Android, APK debug) del plan §6; ajustar `toasts.tres` si hace falta.
  Cubre: R-019-04, R-019-05, R-019-08 y el criterio de hecho de la spec §5. Verifica: resultado anotado en el plan §6.
  (2026-11-29: M1 y M2 correctos según el usuario; `toasts.tres` sin cambios.)

## Cierre

- [x] Definición de hecho (constitución §4): `godot-runner`, `i18n-auditor` y `balance-auditor` en paralelo, después
  `architecture-guardian`. (2026-11-28: suite 2180/2180, sin hallazgos de i18n ni de balance; observaciones menores
  de `architecture-guardian` aplicadas. T-019-10 cerrada el 2026-11-29.)
- [x] `system-documenter spec 019` (`docs/systems/ui.md`); `architecture.md`, CLAUDE.md y la casilla de ACTION_PLAN de
  plan D15.
- [x] Estado del spec actualizado en `spec.md` y en `specs/README.md §6`.
