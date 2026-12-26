# Arquitectura Técnica — Proyecto Cajas (v0.6.1 Alpha, Godot 4.8)

## 1. Principios de Diseño

- **Motor y física:** Godot 4.8, renderer **Forward Plus**, física **Jolt Physics**.
- **Data-Driven (`Resource`):** 11 ítems (`data/items/*.tres`), 36 mejoras (`data/upgrades/*.tres`) y 9 zonas (`data/zones/*.tres`).
- **Generación procedural determinista por semilla:** [`ZoneLayoutGenerator`](../src/world/procedural/zone_layout_generator.gd) + [`ProceduralZoneBuilder`](../src/world/procedural/procedural_zone_builder.gd) + [`WorldManager`](../src/world/world_manager.gd) generan las 9 zonas en runtime desde `run_seed`, garantizando:
  - Área exacta en `m²` (`target_area_m2` en múltiplos de celdas `2m × 2m = 4 m²`).
  - Formas no rectangulares (`RECT_CLASSIC`, `RECT_WIDE`, `L_LEFT`, `L_RIGHT`, `T_SHAPE`, `CROSS_WINGS`, `Z_STAGGER`, más 3 variantes para `zone_09`).
  - Paredes perimetrales fusionadas con desplazamiento hacia adentro (`0.09m`) para sellado sin *z-fighting* entre zonas contiguas.
  - Cantidades iniciales exactas con posiciones/orden barajados determinísticamente.

---

## 2. Capas de Física 3D

| Bit / Número | Nombre | Uso |
| :--- | :--- | :--- |
| Layer 1 (`1`) | `World` | Piso, paredes, techos, estanterías, portón cerrado, mesas, rampas y barandas |
| Layer 2 (`2`) | `Player` | `CharacterBody3D` del jugador |
| Layer 3 (`4`) | `Interactable` | Cajas/basura (`RigidBody3D`), `BuildPad`, `ShutterGate`, `TrashBin`, `OpenShippingBox`, `ShippingDock`, `HandTruck`, `ParkTerminal` |
| Layer 4 (`8`) | `DropTrigger` | Zonas `Area3D` (contenedor, bahías de despacho, cintas, escáner, desviador) |

---

## 3. Autoloads

1. **`InputBootstrap`** (`src/autoload/input_bootstrap.gd`): registra `InputMap` (`WASD`, `Shift`, `Espacio`, `E`, `G`, `F`, `Esc`, `Tab`).
2. **`EventBus`** (`src/autoload/event_bus.gd`): hub único de señales entre gameplay, audio, economía, progresión y UI.
3. **`AudioManager`** (`src/autoload/audio_manager.gd`): 12 efectos `.wav` procedurales con control de volumen maestro.
4. **`EconomyManager`** (`src/autoload/economy_manager.gd`): dinero, `total_earned` y `payout_multiplier`.
5. **`ProgressionManager`** (`src/autoload/progression_manager.gd`): `VERSION_STRING = "0.6.1-alpha"`, `TOTAL_ZONES = 9`, `TOTAL_UPGRADES = 36`, `MAX_AGVS = 18`, `run_seed`, `zone_layouts`, `get_active_zone_id()`, `get_next_objective_text()`.
6. **`SaveManager`** (`src/autoload/save_manager.gd`): JSON v3 en `user://save_data.json` persistiendo `run_seed`, economía, 9 zonas, 36 mejoras, backlogs y volumen.

---

## 4. Pipeline Procedural de Mundo

```text
main.gd (--no-save / --seed=N / SaveManager.load_game)
  └── WorldManager.build_world(run_seed)
        ├── zone_01..zone_08 → ZoneLayoutGenerator.generate_layout()
        │                    → ProceduralZoneBuilder.build_indoor_zone()
        │                    → exit_world_pos encadena la siguiente zona
        └── zone_09          → ProceduralZoneBuilder.build_outdoor_park()
```

- **Gestión de iluminación:** `WorldManager._sync_zone_lighting()` mantiene activas las `OmniLight3D` solo en las zonas desbloqueadas más la siguiente nave inmediata detrás del portón.
- **Portones dinámicos:** `ShutterGate` soporta `front_material` personalizado (`SECTOR B`, `PARQUE EXTERIOR`) y `GateLabel` `Label3D` dinámico para `SECTOR C..H`.
- **Remodelado multi-losa:** `WarehouseZone.remodel_floor_meshes` reemplaza el material de todas las losas de piso en formas `L/T/Alas/Z`.
- **CLI útiles:** `--no-save` omite cargar el guardado; `--seed=123456` fuerza una semilla exacta al iniciar.

---

## 5. Diseño Preparado para Multijugador Co-op (ENet Host-Authoritative)

El diseño procedural actual por semilla deja una base ideal para sumar **cooperativo de 2 a 4 jugadores** en `v0.8.0` (preparando los contratos desde `v0.6.2`):

- **Ventaja clave de `run_seed`:** El Host (peer `1`) **no envía mallas ni escenas** por red; transmite únicamente `run_seed` + el snapshot/deltas de estado. Cada cliente reconstruye exactamente las mismas 9 zonas en local con **cero tráfico de geometría**.
- **Autoridad estricta en Host (peer `1`):**
  - `EconomyManager`, `ProgressionManager`, `OrderSpawner`, `AGVRobot`, `DeliveryTruck` y `ShippingDock` ejecutan su lógica solo en el Host.
  - Los clientes envían RPCs de solicitud (`request_interact`, `request_pickup`, `request_drop`, `request_throw`, `request_purchase`) y reciben confirmación/estado replicado.
- **Propiedad exclusiva y *Team Lift*:**
  - `CarryableItem` y `HandTruck` reservarán `carrier_peer_id: int` (`0` = libre) y `secondary_carrier_peer_id: int` para el levantamiento cooperativo de cargas pesadas (`Maquinaria Pesada` y pallets), evitando duplicaciones o conflictos entre amigos.
- **Persistencia parcial multi-sesión (`SaveManager` v4):**
  - Cada ítem inicial recibe un ID determinista (`zone_id + ":" + spawn_index`). El archivo guardado registra qué ítems ya fueron limpiados/despachados y los ítems activos extra, permitiendo pausar y retomar una campaña **titánica de 6–10 horas** en múltiples sesiones sin re-spawnear trabajo ya hecho.
- **Avatares y sincronización ligera:**
  - Cada jugador conectado instancia un avatar low-poly visible para los demás peers (casco y chaleco de color asignado, nameplate `Label3D`, estado de caja en mano / zorra / vehículo).
  - La posición/rotación de jugadores y paquetes activos usa `MultiplayerSynchronizer` con interpolación/compresión de snapshots (y fallback listo para Steam/Relay más adelante sin cambiar el gameplay).

