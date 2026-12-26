# Arquitectura Técnica — Proyecto Cajas (v0.9.2 Beta, Godot 4.8)

## 1. Principios de Diseño

- **Motor y física:** Godot 4.8, renderer **Forward Plus**, física **Jolt Physics**.
- **Data-Driven (`Resource`):** 11 ítems (`data/items/*.tres`), **39 mejoras** (`data/upgrades/*.tres`) y 9 zonas (`data/zones/*.tres`).
- **Generación procedural determinista por semilla:** [`ZoneLayoutGenerator`](../src/world/procedural/zone_layout_generator.gd) + [`ProceduralZoneBuilder`](../src/world/procedural/procedural_zone_builder.gd) + [`WorldManager`](../src/world/world_manager.gd) generan las 9 zonas en runtime desde `run_seed`, garantizando área exacta (`2m × 2m = 4 m²/celda`), formas no rectangulares (`RECT_CLASSIC`, `RECT_WIDE`, `L_LEFT`, `L_RIGHT`, `T_SHAPE`, `CROSS_WINGS`, `Z_STAGGER`, más 3 variantes de parque), paredes perimetrales selladas (`0.09m`) y consumo determinista de RNG **antes** de filtrar `cleared_item_ids`.
- **Navegación BFS compartida:** [`GridPathfinder`](../src/world/procedural/grid_pathfinder.gd) resuelve rutas en la grilla `2m × 2m` excluyendo racks y cintas transportadoras tanto para `AGVRobot` como para `NPCWorker`.

---

## 2. Capas de Física 3D

| Bit / Número | Nombre | Uso |
| :--- | :--- | :--- |
| Layer 1 (`1`) | `World` | Piso, paredes, techos, racks, portón cerrado, mesas, rampas y barandas |
| Layer 2 (`2`) | `Player` | `CharacterBody3D` del jugador |
| Layer 3 (`4`) | `Interactable` | Cajas/basura (`RigidBody3D`), `BuildPad`, `ShutterGate`, `TrashBin`, `OpenShippingBox`, `ShippingDock`, `HandTruck`, `Forklift`, `ParkTerminal` |
| Layer 4 (`8`) | `DropTrigger` | Zonas `Area3D` (contenedor, muelles de despacho, cintas, escáner, desviador, sensor de autoelevador) |

---

## 3. Autoloads (8 Singletons)

1. **`InputBootstrap`** (`src/autoload/input_bootstrap.gd`): registra `InputMap` (`WASD`, `Shift`, `Espacio`, `E`, `G`, `F`, `R`, `Q`, `M`, `Esc`, `Tab`).
2. **`EventBus`** (`src/autoload/event_bus.gd`): hub único de señales entre gameplay, audio, economía, progresión, eventos, red y UI.
3. **`EconomyManager`** (`src/autoload/economy_manager.gd`): dinero, `total_earned`, `payout_multiplier`, **`prestige_level`** (`+50%` por nivel) y `get_effective_multiplier()`.
4. **`ProgressionManager`** (`src/autoload/progression_manager.gd`): `VERSION_STRING = "0.9.2-beta"`, `TOTAL_ZONES = 9`, `TOTAL_UPGRADES = 39`, `MAX_AGVS = 18`, `run_seed`, `campaign_mode`, `cleared_item_ids`, `can_prestige()`, `perform_prestige()`.
5. **`SaveManager`** (`src/autoload/save_manager.gd`): JSON **v5** en `user://save_data.json` persistiendo `run_seed`, `campaign_mode`, economía/prestigio, 9 zonas, 39 mejoras, ítems limpiados, stats y `settings` (`master_volume`, `ambient_volume`, `fov`, `mouse_sens`, `quality_preset`).
6. **`AudioManager`** (`src/autoload/audio_manager.gd`): 12 SFX `.wav` con pool + 2 pistas ambiente loopeables (`ambience_hum.wav` / `ambience_park.wav`) con cambio automático entre galpones interiores y Parque Exterior.
7. **`NetworkManager`** (`src/autoload/network_manager.gd`): ENet Host-Authoritative (`2–4` jugadores, puerto `24567`), snapshot inicial + deltas confiables, transform sync ~15 Hz, pings `[Q]`, eventos sincronizados y forwarding de compras al Host.
8. **`DemandEventManager`** (`src/autoload/demand_event_manager.gd`): rotación temporizada de picos de demanda (*Hot Sale*, *Cyber Monday*, *Inspección Aduana*, *Ola Express*).

---

## 4. Vehículos, Automatización y Co-op

- **`Forklift`** (`src/logistics/forklift.gd`, `assets/models/forklift.glb`): vehículo `CharacterBody3D` con 4 slots `2×2`, mástil animado `[F]`, `DeliverySensor` automático, bloqueo `driver_peer_id` y spawn garantizado en celda interior (`_take_interior_cell`) orientado hacia el centro.
- **`AGVRobot`** (`src/automation/agv_robot.gd`) y **`NPCWorker`** (`src/automation/npc_worker.gd`): ejecutan navegación BFS por celdas y autoridad solo en Host cuando `NetworkManager.is_online`.
- **`RemotePlayerAvatar`** (`src/player/remote_player_avatar.gd`): representación low-poly interpolada con casco, chaleco de color, franjas reflectivas, nameplate y caja sostenida.
- **Flags CLI útiles:** `--no-save`, `--seed=123456` y `--titanic`.
