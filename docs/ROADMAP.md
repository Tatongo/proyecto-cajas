# Hoja de Ruta — Proyecto Cajas

## Fase 0 — Base del Repo y Documentación ✅
- [x] Estructura Git y proyecto Godot 4.8 (`Forward Plus` + `Jolt Physics`).
- [x] Documentación base en `docs/` (`GDD`, `ARCHITECTURE`, `ART_DIRECTION`, `ROADMAP`) ignorada por Godot (`.gdignore`).
- [x] Paleta y materiales base de la **Opción 3: Low-Poly Limpio Indie**.
- [x] Autoloads mínimos (`InputBootstrap`, `EventBus`, `EconomyManager`, `ProgressionManager`, `SaveManager`).
- [x] Sistema *data-driven* (`CarryableData`, `UpgradeData`, `ZoneData` y `.tres` iniciales).

## Fase 1 — Vertical Slice Galpón 1 (Prototipo Jugable Base) ✅
- [x] Jugador FPS (`WASD`, `Shift`, `Espacio`, `Esc`) con raycast de interacción.
- [x] Carga física estricta de **1 solo ítem** con tiempo de levantamiento y lentitud en cajas pesadas.
- [x] Contenedor de basura verde (`TrashBin`), mesa de embalaje (`OpenShippingBox`), zona de despacho (`ShippingDock`) y generador continuo (`OrderSpawner`).
- [x] `BuildPad`s diegéticos en el piso (remodelación de piso/luces + mejora de zorra/asistencia).
- [x] Portón enrollable (`ShutterGate` — `SECTOR B`) con animación y desbloqueo de zona.
- [x] HUD mínimo con dinero, checklist de rescate, ítem en mano, barra de esfuerzo y toasts.

## Fase 2 — Remodelación Profunda y Primera Automatización ✅
- [x] Assets PBR y modelos low-poly modulares (`.glb`) para el Galpón 1, máquinas, camiones y exterior.
- [x] `ConveyorBelt` motorizada con scroll de textura y centrado automático de cajas.
- [x] `AutoScanner` láser (+35% de pago y LED verde) y `SorterDiverter` para separar envíos `EXPRESS`.
- [x] `HandTruck` (zorra física de 3 cajas): apilar/descargar (`F`), empujar (`E`), estacionar (`G`) y despacho/descarte en lote.
- [x] Guardado/carga JSON (`SaveManager` v2 con volumen) + menú de gestión (`PauseMenu` en `Esc`/`Tab`).
- [x] Audio procedural (`AudioManager` + 12 efectos `.wav`: pasos, cajas, tacho, embalaje, sellado, escáner, cobro, mejoras, portón, bocina).

## Fase 3 — Nave Central (Sector B) y Robots ✅
- [x] Escena completa de `zone_02_main_hall.tscn` (20m × 22m, sucia/abandonada al abrir el portón: 8 basuras y 6 envíos atrasados).
- [x] Nuevos tipos de paquetes: `Express` (`parcel_express.tres`), `Frágil` (`parcel_fragile.tres`) y `Pallet Pesado` (`crate_pallet_heavy.tres`).
- [x] Robots autónomos `AGVRobot` (`AGV-01` en G1, `AGV-02/03` en Sector B, `AGV-04/05` en Parque Industrial) y múltiples muelles de despacho (incluyendo `EXPRESS x1.5`).
- [x] Remodelación propia del Sector B y portón enrollable `PARQUE EXTERIOR`.

## Fase 4 — Parque Industrial y Mirador ✅
- [x] Patio exterior asfaltado (`zone_03_industrial_park.tscn`) conectando `Nave Express` y `Centro Robótico` + 2 `DeliveryTruck` animados con bonus por lote.
- [x] Embellecimiento del parque (8 árboles en canteros, cartel monumental y alumbrado público).
- [x] Torre de Control / Mirador elevada con rampa caminable y terminal de estadísticas (`ParkTerminal`).
- [x] Verificación integral automatizada (28/28 checks) y 6 capturas Forward+ en Godot 4.8 Vulkan.

## Próximos pasos opcionales (Post-1.0)
- [ ] Cintas transportadoras elevadas conectando físicamente Galpón 1 ↔ Sector B ↔ Parque.
- [ ] Navegación `NavigationAgent3D` con evitación dinámica entre AGVs y paredes.
- [ ] Audio ambiente industrial sutil, `LightmapGI` horneado y LODs para parques más grandes.
- [ ] Exportación de ejecutables para Windows/Linux.
