# Arquitectura Técnica — Proyecto Cajas (Godot 4.8)

## 1. Principios de Diseño

- **Motor y física:** Godot 4.8, renderer **Forward Plus**, física **Jolt Physics** (mejor estabilidad y rendimiento para decenas/cientos de cajas `RigidBody3D`).
- **Data-Driven (`Resource`):** Nuevos ítems, mejoras y zonas se agregan creando archivos `.tres` en `data/` sin editar la lógica central.
- **Bajo acoplamiento por señales:** Los sistemas se comunican mediante `EventBus` y nodos bien encapsulados.
- **Tipado estático en GDScript:** Todas las variables exportadas, parámetros y retornos llevan tipos explícitos para detectar errores rápido.
- **Preparado para crecer:** Las máquinas (`BaseMachine`, `ConveyorBelt`) y las zonas (`WarehouseZone`, `ShutterGate`) comparten contratos simples para poder sumar contenido sin refactorizar.

---

## 2. Capas de Física 3D (`layer_names`)

| Bit / Número | Nombre | Uso |
| :--- | :--- | :--- |
| Layer 1 (`1`) | `World` | Piso, paredes, estanterías, portón cerrado, mesas |
| Layer 2 (`2`) | `Player` | `CharacterBody3D` del jugador |
| Layer 3 (`4`) | `Interactable` | Cajas/basura (`RigidBody3D`), `BuildPad`, interruptor de `ShutterGate`, `TrashBin`, `OpenShippingBox`, `ShippingDock` |
| Layer 4 (`8`) | `DropTrigger` | Zonas `Area3D` que aceptan ítems tirados físicamente (ej. boca del contenedor, bahía de despacho) |

**Notas de máscaras:**
- `CarryableItem`: en el suelo usa `layer = 4` (Interactable) y `mask = 5` (World + Interactable, para apilarse sobre otras cajas). Mientras el jugador lo carga pasa a `layer = 0`, `mask = 0` y `freeze = true`.
- `InteractionRay` del jugador: `collision_mask = 4` (solo detecta `Interactable`).
- `DropTrigger` (`Area3D`): `collision_layer = 8`, `collision_mask = 4`.

---

## 3. Autoloads (Singletons)

1. **`InputBootstrap`** (`src/autoload/input_bootstrap.gd`):
   - Registra las acciones en `InputMap` al iniciar si todavía no existen.
2. **`EventBus`** (`src/autoload/event_bus.gd`):
   - Catálogo único de señales globales:
     - `money_changed(new_amount: int, delta: int)`
     - `item_picked_up(item: Node)`
     - `item_dropped(item: Node)`
     - `trash_disposed(payout: int, zone_id: StringName)`
     - `package_shipped(payout: int, was_backlog: bool, zone_id: StringName)`
     - `backlog_progress_changed(zone_id: StringName, trash_done: int, trash_total: int, orders_done: int, orders_total: int)`
     - `backlog_cleared(zone_id: StringName)`
     - `upgrade_purchased(upgrade: UpgradeData)`
     - `zone_unlocked(zone_id: StringName)`
     - `hud_toast_requested(message: String)`
3. **`EconomyManager`** (`src/autoload/economy_manager.gd`):
   - Administra `money`, `total_earned`, `payout_multiplier` y helpers `add_money`, `can_afford`, `spend_money`, `add_payout_bonus`.
4. **`ProgressionManager`** (`src/autoload/progression_manager.gd`):
   - Administra zonas desbloqueadas, mejoras compradas, backlogs limpios y modificadores globales de carga (`heavy_speed_bonus`, `lift_time_multiplier`).
5. **`SaveManager`** (`src/autoload/save_manager.gd`):
   - Serialización JSON a `user://save_data.json` (dinero, mejoras, zonas y backlogs). Listo para extenderse con máquinas colocadas e inventario del mundo.

---

## 4. Contrato de Interacción

Cualquier nodo en Layer 3 (`Interactable`) que quiera responder al raycast del jugador puede implementar estos métodos opcionales (duck typing limpio):

- `get_interaction_prompt(player: Node) -> String` — Texto contextual en el HUD.
- `interact(player: Node) -> void` — Acción al tocar `E` / Click izquierdo.
- `secondary_interact(player: Node) -> void` — Acción al tocar `F` (ej. sellar caja).
- `get_pickup_duration(player: Node) -> float` — Si existe y es `> 0.0`, exige mantener `E` ese tiempo (usado en `CarryableItem` para cajas medianas/pesadas).

---

## 5. Cómo Agregar Contenido Nuevo Sin Romper Nada

- **Nuevo paquete o basura:** Duplicar un `.tres` en `data/items/`, ajustar `weight_kg`, `pickup_time`, `speed_multiplier`, `payout`, `mesh_size` y colores.
- **Nueva mejora o remodelación:** Crear un `.tres` en `data/upgrades/`, asignarle un `BuildPad` en la escena y escuchar `EventBus.upgrade_purchased` en el nodo/zona que deba reaccionar.
- **Nueva máquina de automatización:** Extender `BaseMachine` (`src/automation/base_machine.gd`), definir su `Area3D` y lógica en `_physics_process`.
- **Nueva nave / galpón:** Crear una escena en `src/world/zones/`, agregarle `WarehouseZone` y un `.tres` en `data/zones/`, y conectarla con un `ShutterGate`.
