# Hoja de Ruta — Proyecto Cajas (0.5 Alpha → 1.0.0)

> Re-clasificamos el hito anterior (`eeacfb7`, 3 zonas estáticas) como **v0.5 Alpha**. Este roadmap integra desde el vamos el **multijugador cooperativo (2–4 jugadores)** y la **escala titánica** (**6–10 horas solo / ~3 horas muy divertidas con amigos**) hasta **v1.0.0**.

---

## v0.5 Alpha — Vertical Slice de 3 Zonas Base ✅ *(commit `eeacfb7`)*
- [x] **0.5.0:** Jugador FPS (`WASD`, `Shift`, `Espacio`), carga física estricta de 1 ítem con esfuerzo/peso, `TrashBin`, `OpenShippingBox`, `ShippingDock`, `OrderSpawner`, `BuildPad`, `ShutterGate`, HUD base y estilo **Opción 3: Low-Poly Limpio Indie**.
- [x] **0.5.1:** Zorra física (`HandTruck` de 3 cajas), `AudioManager` + 12 `.wav` SFX, `ConveyorBelt`, `AutoScanner`, `SorterDiverter`, `AGVRobot` (01–05), `DeliveryTruck`, `PauseMenu` (`Esc`/`Tab`) y `SaveManager` v2.
- [x] **0.5.2:** 3 zonas estáticas (`Galpón 1` → `Sector B` → `Parque Industrial + Mirador`), verificadas 28/28 en Godot 4.8 Forward+.

---

## v0.6 Alpha — Expansión Procedural a 9 Zonas y Base MP-Ready 🚧 *(En curso)*
- [x] **0.6.0:** Arquitectura de generación procedural determinista por semilla (`run_seed` + `SaveManager` v3): [`ZoneLayoutGenerator`](../src/world/procedural/zone_layout_generator.gd) mantiene la **superficie exacta en `m²`** de cada nave mientras varía semi-aleatoriamente su forma y medidas (`Rectángulo`, `Ancho`, `Forma L-Izq`, `Forma L-Der`, `Forma T`, `Alas Dobles`, `Escalonado Z`, y 3 variantes de Parque Exterior).
- [x] **0.6.1:** **9 zonas continuas** (`zone_01`..`zone_09`), orden y ubicación inicial aleatoria de estaciones/racks/basura/ítems respetando **cantidades exactas por balanceo**, **3 nuevos tipos de carga** (`Refrigerado`, `Aduana`, `Maquinaria Pesada`), **36 mejoras**, **18 AGVs**, `HUD` con semilla/forma/`m²`, `PauseMenu` con `"Nueva Partida (Nueva Semilla)"` y flag `--seed=N`.
- [ ] **0.6.2 (Base MP-Ready + Persistencia Multi-Sesión + Conexión Inter-Zonas):**
  - `SaveManager` v4 con persistencia parcial de ítems/basura/progreso por zona usando IDs deterministas (indispensable para jugar campañas de **6–10 horas** en varias sesiones sin re-spawnear lo ya limpiado).
  - Locks de propiedad (`carrier_peer_id` y `secondary_carrier_peer_id`) en `CarryableItem` y `HandTruck` para evitar conflictos entre jugadores.
  - Cintas transportadoras elevadas / túneles conectando físicamente zonas consecutivas (`G1 ↔ SB ↔ ... ↔ PK`).
  - Minimapa / plano interactivo de las 9 formas de la semilla actual en el menú de gestión.

---

## v0.7 Alpha — Escala Titánica, Profundidad Logística y Vehículos
- [ ] **0.7.0 (Escala Titánica y Balance de Campaña):** Escalado real de volumen de basura, embalaje, pedidos y costos de mejora por zona, con selector de campaña (**`Estándar`** vs **`Titánica: 6–10h Solo / ~3h Co-op`**), escáner de mano portátil y manifiestos de pedido.
- [ ] **0.7.1 (Mecánicas Activas y Físicas Divertidas):** SLA/timer en `EXPRESS`, degradación térmica en `FRÍO` (`parcel_cold`), daño medido en `FRÁGIL` por impactos físicos, **lanzar/pasar cajas livianas** y **levantamiento cooperativo (*Team Lift*)** entre 2 jugadores para `Maquinaria Pesada` y pallets.
- [ ] **0.7.2 (Vehículos y Herramientas Pesadas):** Transpaleta eléctrica y **autoelevador conducible** para mover pallets y maquinaria pesada (`38 kg`) a través de las 9 zonas sin penalización de velocidad.

---

## v0.8 Beta — Multijugador Co-op, IA de Navegación y Eventos
- [ ] **0.8.0 (Multijugador Co-op 2–4 Jugadores — ENet Host-Authoritative):**
  - Lobby **Crear / Unirse** (IP directa / LAN, con capa abstracta lista para Steam/Relay).
  - Sincronización instantánea de las 9 zonas enviando solo `run_seed` + snapshot de estado/deltas (cero tráfico de geometría).
  - Avatares low-poly con casco y chaleco de color por jugador, `Label3D` con nombre, `MultiplayerSpawner`/`MultiplayerSynchronizer`.
  - Pings 3D (`Q`) para coordinar tareas entre sectores y **drop-in / drop-out** sobre la partida guardada del Host.
- [ ] **0.8.1 (IA de Navegación y Automatización Modular):** `NavigationRegion3D` + `NavigationAgent3D` horneado dinámicamente por semilla para los 18 AGVs (autoridad en Host), brazos robóticos de embalaje y colocación libre en grilla (`ghost preview`).
- [ ] **0.8.2 (Operarios NPC y Eventos de Demanda):** Operarios NPC contratables (clave para hacer más llevadero el modo solo en escala titánica) + picos de demanda (*Hot Sale*, *Cyber Monday*, *Inspección de Aduana*).

---

## v0.9 Beta — Pulido Visual, Audio Co-op, Rendimiento y Balance
- [ ] **0.9.0 (Audio Ambiente y Feedback Co-op):** Audio ambiente industrial por sector (zumbido fluorescente viejo → silencio limpio al remodelar, frío en Sector C, camiones y viento en Parque), SFX sincronizados por red y ciclo día/tarde opcional.
- [ ] **0.9.1 (Optimización a Escala Titánica + Red):** Culling/streaming inteligente de zonas lejanas, compresión/interpolación de snapshots físicos en red, perfiles gráficos (`Bajo/Medio/Alto`), tutorial contextual y accesibilidad (FOV, sensibilidad, remapeo).
- [ ] **0.9.2 (Calibración de Pacing 6–10h Solo / ~3h Co-op + Prestigio):** Playtest de curvas económicas en 1 jugador y 3–4 jugadores, estadísticas por jugador (cajas despachadas, basura limpiada, rescates) y segunda sucursal regional (prestigio).

---

## v1.0.0 — Lanzamiento Estable (Solo + Co-op)
- [ ] Suite completa de QA manual + E2E multi-semilla + sesiones co-op sin regresiones.
- [ ] Builds exportadas y probadas para **Windows (`.exe`)** y **Linux**.
- [ ] Guía rápida en-juego, créditos y estabilidad de guardado con migración de versiones.
