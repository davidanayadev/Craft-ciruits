# Controles de PC

Fuente de verdad de las teclas de escritorio (Windows, banco de pruebas según ADR 0001). Android es el producto y
usa toque y joystick flotante: cada acción de esta página tiene su botón en pantalla. Los valores reales viven en la
sección `[input]` de `game/project.godot`. `game/tests/unit/test_input_map.gd` comprueba que cada acción existe y
tiene una tecla, y fija además Enter y Enter del teclado numérico para `confirm` y R para `sonar_pulse`; las demás
teclas concretas no las fija ningún test. Si una tecla cambia, se cambia en el InputMap y aquí.

## Teclas implementadas

| Acción (InputMap) | Tecla | Equivalente táctil |
|---|---|---|
| `move_forward` / `move_back` / `move_left` / `move_right` | W A S D o flechas | Joystick flotante |
| `run` | Shift | Joystick pasado el 80 % |
| `attack` | Espacio o clic izquierdo | Botón de ataque del HUD |
| `interact` | E | Botón "Interactuar" del HUD |
| `open_storage` | Tab | Botón de almacenamiento del HUD |
| `use_consumable` | Q | Botón de consumibles / "Usar" |
| `sonar_pulse` | R | Toque en el sonar del HUD |
| `pause` | Escape | Botón "•••" / atrás |
| `confirm` | Enter / Enter del teclado numérico | Botón de confirmar de la pantalla de colocación |

## Dentro de las pantallas

Las pantallas (inventario, contenedor, banco, colocación) no tienen atajos propios salvo cerrar: Escape (atrás) o
clic fuera del panel. Todo lo demás es clic:

| Acción de pantalla | Tecla hoy |
|---|---|
| "Coger todo" (contenedor) | Ninguna |
| "Pasar" / "Colocar..." (contenedor) | Ninguna |
| Equipar, quitar, tirar, usar | Ninguna (salvo Q para usar) |
| Pestañas del banco | Ninguna |

## Candidatos (sin decidir)

Propuestas para cuando haya una spec propia de atajos de teclado en pantallas. Ninguna está en el InputMap.
Criterio propuesto (pendiente de confirmar): teclas habituales en juegos de PC, sin chocar con las de arriba, y una
sola acción por tecla en cada contexto.

| Candidato | Acción | Motivo |
|---|---|---|
| F dentro del contenedor | "Coger todo" | PMV.md §10: recoger lo de un zombi cuesta tres toques. Enter no sirve: `confirm` ya lo usa la pantalla de colocación. F fuera de pantallas queda libre; la spec debe fijar que solo actúa con el contenedor abierto |
| I | Abrir el inventario (además de Tab) | Es la tecla más común para el inventario |

Descartados por ahora:

| Tecla | Acción | Motivo |
|---|---|---|
| F | Interactuar (además de E) | E basta y F se reserva para "Coger todo" |
| 1–9 | Uso rápido de consumibles | Solo tiene sentido con más de un consumible; hoy basta Q |
| Ctrl o C | Agacharse | Fuera del MVP: no hay mecánica; no reservar |
| M | Mapa | Fuera del MVP (mundo por zonas, SPECS.md §26) |

Reglas para añadir una tecla (criterio propuesto, pendiente de confirmar): se crea como acción del InputMap con
nombre en inglés, se lee desde `PlayerInput` o desde la pantalla sin comprobar plataforma, tiene botón táctil
equivalente, y se apunta en las tablas de esta página.
