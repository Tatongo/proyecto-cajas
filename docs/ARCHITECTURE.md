# Arquitectura Técnica — Proyecto Cajas (Godot 4.8)

## 1. Principios de Diseño

- **Motor y física:** Godot 4.8, renderer **Forward Plus**, física **Jolt Physics** (estabilidad y rendimiento para decenas de cajas `RigidBody3D`).
- **Data-Driven (`Resource`):** Nuevos ítems, mejoras y zonas se agregan creando archivos `.tres` en `data/` sin editar la lógica central.
- **Bajo acoplamiento por señales:** Los sistemas se comunican mediante `EventBus` y contratos simples de interacción/activación.
- **Tipado estático en GDScript:** Variables exportadas, parámetros y retornos con tipos explícitos.
- **Extensible por zona y máquina:** `BaseMachine`, `UpgradeActivator`, `WarehouseZone` y `ShutterGate` permiten seguir agregando galpones, máquinas y camiones sin refactorizar.

---

## 2. Capas de Física 3D (`layer_names`)

| Bit / Número | Nombre | Uso |
| :--- | :--- | :--- |
| Layer 1 (`1`) | `World` | Piso, paredes, estanterías, portón cerrado, mesas, rampas y barandas |
| Layer 2 (`2`) | `Player` | `CharacterBody3D` del jugador |
| Layer 3 (`4`) | `Interactable` | Cajas/basura (`RigidBody3D`), `BuildPad`, `ShutterGate`, `TrashBin`, `OpenShippingBox`, `ShippingDock`, `HandTruck`, `ParkTerminal` |
| Layer 4 (`8`) | `DropTrigger` | Zonas `Area3D` que aceptan ítems tirados físicamente (contenedor, bahía de despacho, cintas, escáner, desviador) |

**Notas de máscaras:**
- `CarryableItem`: en el suelo usa `layer = 4` (Interactable) y `mask = 5` (World + Interactable). Mientras lo carga el jugador o un AGV/zorra pasa a `layer = 0`, `mask = 0` y `freeze = true`.
- `InteractionRay` del jugador: `collision_mask = 4` (solo detecta `Interactable`).
- `DropTrigger` (`Area3D`): `collision_layer = 8`, `collision_mask = 4`.

---

## 3. Autoloads (Singletons)

1. **`InputBootstrap`** (`src/autoload/input_bootstrap.gd`):
   - Registra las acciones en `InputMap` al iniciar (`move_*`, `jump`, `sprint`, `interact`, `drop`, `secondary_interact`, `toggle_menu` en `Tab` y `pause` en `Esc`).
2. **`EventBus`** (`src/autoload/event_bus.gd`):
   - Catálogo global de señales:
     - `money_changed(new_amount: int, delta: int)`
     - `item_picked_up(item: Node)` / `item_dropped(item: Node)`
     - `trash_disposed(payout: int, zone_id: StringName)`
     - `package_shipped(payout: int, was_backlog: bool, zone_id: StringName)`
     - `backlog_progress_changed(zone_id: StringName, trash_done: int, trash_total: int, orders_done: int, orders_total: int)`
     - `backlog_cleared(zone_id: StringName)`
     - `upgrade_purchased(upgrade: UpgradeData)`
     - `zone_unlocked(zone_id: StringName)`
     - `hud_toast_requested(message: String)`
     - `scanner_beeped()` / `box_sealed()`
     - `shutter_opened(zone_id: StringName)`
     - `truck_departed(zone_id: StringName, bonus: int)`
     - `automation_stats_changed()`
     - `state_loaded()`
3. **`AudioManager`** (`src/autoload/audio_manager.gd`):
   - Pool de reproducción SFX para los 12 `.wav` en `assets/audio/sfx/`, control de volumen maestro y conexión reactiva a `EventBus`.
4. **`EconomyManager`** (`src/autoload/economy_manager.gd`):
   - Administra `money`, `total_earned`, `payout_multiplier` y helpers `add_money`, `can_afford`, `spend_money`, `add_payout_bonus`, `reset_progress`.
5. **`ProgressionManager`** (`src/autoload/progression_manager.gd`):
   - Administra las 12 mejoras (`TOTAL_UPGRADES = 12`), 3 zonas, backlogs limpios, modificadores de carga, `get_automation_summary()`, `get_next_objective_text()`, `autosave_enabled` y `reset_progress()`.
6. **`SaveManager`** (`src/autoload/save_manager.gd`):
   - Serialización JSON a `user://save_data.json` (dinero, ganancias totales, mejoras, zonas, backlogs y `master_volume`), `has_save()`, `reset_save()` y emisión de `state_loaded`. En `main.gd`, el argumento `--no-save` omite la carga automática.

---

## 4. Contrato de Interacción

Cualquier nodo en Layer 3 (`Interactable`) puede implementar:

- `get_interaction_prompt(player: Node) -> String` — Texto contextual en el HUD.
- `interact(player: Node) -> void` — Acción principal (`E` / Click izquierdo).
- `secondary_interact(player: Node) -> void` — Acción secundaria (`F`, ej. sellar caja o cargar/descargar zorra).
- `get_pickup_duration(player: Node) -> float` — Si es `> 0.0`, exige mantener `E` ese tiempo.

---

## 5. Módulos Principales

- **Logística (`src/logistics/`):**
  - `CarryableItem`: soporta `is_scanned` (+35% valor y brillo verde), `is_on_cart`, `claimed_by_agv`, variantes visuales (`EXPRESS`/`FRÁGIL`) y aviso por caída brusca en frágiles.
  - `HandTruck`: carro físico de 3 slots desbloqueado por `tool_hand_truck`. Permite apilar/sacar (`F`), empujar a velocidad `1.0x` (`E`), estacionar (`G`), y despachar o tirar lotes completos en `ShippingDock` / `TrashBin`.
  - `ShippingDock`: soporta `ship_item_direct()`, `express_bonus_multiplier`, `only_express` y despacho en lote desde zorra.
  - `OrderSpawner`: admite `spawn_order_now()`, `required_upgrade_id` y reactivación limpia tras `state_loaded`.
- **Automatización (`src/automation/`):**
  - `BaseMachine` + `ConveyorBelt`: empuje con centrado lateral y scroll de UV independiente por cinta.
  - `AutoScanner`: plano láser rojo + LED verde + beep + bonus `+35%`.
  - `SorterDiverter`: paleta animada que desvía cajas `EXPRESS` hacia el ramal lateral.
  - `AGVRobot`: máquina de estados autónoma con reserva exclusiva (`claimed_by_agv`) para recoger y entregar paquetes al muelle asignado.
  - `DeliveryTruck`: se llena cada 4 despachos de su zona, paga bonus de lote, reproduce bocina y anima salida/regreso.
- **Mundo (`src/world/`):**
  - `UpgradeActivator`: muestra u oculta grupos completos de máquinas/decoración según `required_upgrade_id`.
  - `ShutterGate`: portón metálico configurable con `front_material`, `gate_title`, `target_zone_id`, animación y sincronización en `state_loaded`.
  - `ParkTerminal`: consola interactuable en el mirador con resumen global del parque.
  - Escenas continuas montadas en `main.tscn`: `zone_01_small_warehouse.tscn`, `zone_02_main_hall.tscn` y `zone_03_industrial_park.tscn`.
- **Interfaz (`src/ui/`):**
  - `HUD`: dinero, objetivo dinámico, multiplicador, AGVs activos, `% auto`, progreso de rescate del galpón activo, barra de esfuerzo y estado de zorra/ítem en mano.
  - `PauseMenu` (`Esc` / `Tab`): pausa, estadísticas en vivo, slider de volumen SFX, guardar, cargar, reiniciar partida y salir.

---

## 6. Cómo Agregar Contenido Nuevo

- **Nuevo paquete o basura:** Duplicar un `.tres` en `data/items/` (incluye `is_fragile`, `weight_kg`, `pickup_time`, `speed_multiplier`, `payout`).
- **Nueva mejora o expansión:** Crear un `.tres` en `data/upgrades/`, asignarle un `BuildPad` y conectar el grupo destino con `UpgradeActivator`.
- **Nueva máquina:** Extender `BaseMachine` (`src/automation/base_machine.gd`).
- **Nueva nave o patio:** Crear escena en `src/world/zones/` con `WarehouseZone`, definir su `.tres` en `data/zones/` y unirla mediante un `ShutterGate`.
