# Hoja de Ruta — Proyecto Cajas (0.5 Alpha → 1.0.0)

> Re-clasificamos el hito anterior (`eeacfb7`, 3 zonas estáticas) como **v0.5 Alpha**. El proyecto avanzó durante la sesión hasta **v0.9.2 Beta**, con las **9 zonas procedurales**, **multijugador cooperativo ENet (2–4 jugadores)**, **modo Titánica (`6–10h` solo / `~3h` co-op)**, **autoelevador**, **AGVs con pathfinding BFS**, **operarios IA contratables**, **eventos de demanda**, **audio ambiente** y **prestigio**.

---

## v0.5 Alpha — Vertical Slice de 3 Zonas Base ✅ *(commit `eeacfb7`)*
- [x] **0.5.0:** Jugador FPS (`WASD`, `Shift`, `Espacio`), carga física estricta de 1 ítem con esfuerzo/peso, `TrashBin`, `OpenShippingBox`, `ShippingDock`, `OrderSpawner`, `BuildPad`, `ShutterGate`, HUD base y estilo **Opción 3: Low-Poly Limpio Indie**.
- [x] **0.5.1:** Zorra física (`HandTruck` de 3 cajas), `AudioManager` + 12 `.wav` SFX, `ConveyorBelt`, `AutoScanner`, `SorterDiverter`, `AGVRobot` (01–05), `DeliveryTruck`, `PauseMenu` (`Esc`/`Tab`) y `SaveManager` v2.
- [x] **0.5.2:** 3 zonas estáticas (`Galpón 1` → `Sector B` → `Parque Industrial + Mirador`), verificadas `28/28` en Godot 4.8 Forward+.

---

## v0.6 Alpha — Expansión Procedural a 9 Zonas y Base MP-Ready ✅ *(commits `e4c5fde`, `4620fd1`)*
- [x] **0.6.0:** Generación procedural determinista por semilla (`run_seed` + `SaveManager` v3): [`ZoneLayoutGenerator`](../src/world/procedural/zone_layout_generator.gd) mantiene la **superficie exacta en `m²`** variando formas y medidas (`Rectángulo`, `Ancho`, `Forma L-Izq`, `Forma L-Der`, `Forma T`, `Alas Dobles`, `Escalonado Z`, y 3 variantes de Parque Exterior).
- [x] **0.6.1:** **9 zonas continuas** (`zone_01`..`zone_09`), orden y ubicación inicial aleatoria con **cantidades exactas por balanceo**, **3 nuevos tipos de carga** (`Refrigerado`, `Aduana`, `Maquinaria Pesada`), **36 mejoras**, **18 AGVs** y `--seed=N`.
- [x] **0.6.2:** `SaveManager` v4 con persistencia parcial (`cleared_item_ids` / `zone_partial_progress`), locks de propiedad MP-ready (`carrier_peer_id`, `secondary_carrier_peer_id`, `driver_peer_id`), puente elevado `TRANSFER →` inter-zona y minimapa interactivo CAD de 9 zonas (`[M]`).

---

## v0.7 Alpha — Escala Titánica, Profundidad Logística y Vehículos ✅ *(commits `4620fd1`, `7a93147`)*
- [x] **0.7.0:** Modo **Titánica** (`3x` basura/pedidos, `2.8x` costos, flag `--titanic`, selector en `PauseMenu`) y escáner portátil `[R]` (`x1.25` / `x1.35`).
- [x] **0.7.1:** SLA en `EXPRESS`, degradación térmica en `FRÍO`, daño físico en `FRÁGIL`, lanzamiento cargado (`[G]`/RMB) y ping 3D `[Q]` (`PingMarker`).
- [x] **0.7.2:** **Autoelevador Eléctrico conducible** (`Forklift`, `tool_forklift.tres`, `assets/models/forklift.glb` con bobinado verificado) en Sector E: 4 pallets/maquinaria sin lentitud, elevación de mástil `[F]` y despacho por lote.

---

## v0.8 Beta — Multijugador Co-op, IA de Navegación y Eventos ✅ *(commit `7a93147` + Wave 3)*
- [x] **0.8.0:** **Multijugador Co-op 2–4 jugadores (ENet Host-Authoritative, puerto `24567`)**: `NetworkManager`, lobby `Crear / Unirse / Salir` en `PauseMenu`, sincronización por `run_seed` + snapshot/deltas, avatares low-poly con casco y chaleco (`RemotePlayerAvatar`), pings `[Q]` en red y borrado sincronizado. Verificado en test real **2-procesos ENet** (`host 5/5`, `client 6/6`).
- [x] **0.8.1:** [`GridPathfinder`](../src/world/procedural/grid_pathfinder.gd) (BFS sobre grilla `2m × 2m`) integrado en `AGVRobot` para esquivar racks y cintas en formas `L/T/Alas/Z` (autoridad en Host online).
- [x] **0.8.2:** **2 Operarios IA contratables** (`NPCWorker` en `zone_01` y `zone_04`, `TOTAL_UPGRADES = 39`) que priorizan basura → embalaje → despacho, más **`DemandEventManager`** con eventos en vivo (*Hot Sale x1.50*, *Cyber Monday x2.00*, *Inspección Aduana x1.35*, *Ola Express x1.65*), banner dorado HUD y sincronización por red.

---

## v0.9 Beta — Pulido Visual, Audio Ambiente, Ajustes y Prestigio ✅ *(Wave 3 actual)*
- [x] **0.9.0:** 2 pistas ambiente `.wav` loopeables (`ambience_hum.wav` interior / `ambience_park.wav` exterior) con cambio automático al salir al Parque Industrial y control de volumen en `AudioManager`.
- [x] **0.9.1:** Menú `PauseMenu` compacto de **2 columnas** (`1280×720` sin scroll ni desborde) con **FOV (`65°–100°`)**, **Sensibilidad (`40%–220%`)**, **Volumen Ambiente** y **Calidad (`Bajo / Medio / Alto`)** persistidos en **`SaveManager` v5**.
- [x] **0.9.2:** **Prestigio / Expansión Regional (`Abrir Nueva Sucursal +50%`)**: al completar `39/39 (100%)` se habilita reiniciar en una nueva semilla conservando el bono permanente `+0.50x` por sucursal (`P1`, `P2`, ...) y estadísticas históricas.

---

## v1.0.0 — Lanzamiento Estable (Próximo paso)
- [ ] Playtest extendido de pacing en `1 jugador` (6–10h Titánica) y `3–4 jugadores` (~3h Co-op) con ajuste fino de costos si hace falta.
- [ ] *Team Lift* en vivo para 2 jugadores sosteniendo simultáneamente una misma caja pesada, plus colocación modular en grilla (*ghost preview*).
- [ ] Builds exportadas y probadas para **Windows (`.exe`)** y **Linux**.
