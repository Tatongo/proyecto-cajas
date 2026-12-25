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

## Fase 2 — Remodelación Profunda y Primera Automatización
- [ ] Reemplazar bloques prototipo del Galpón 1 por mallas low-poly modulares (`.glb`).
- [ ] Colocar y encadenar `ConveyorBelt` (base ya creada en `src/automation/`).
- [ ] Agregar `AutoScanner` y `SorterDiverter` para separar automáticamente por zona/etiqueta.
- [ ] Zorra / carro de mano físico (llevar varias cajas a la vez).
- [ ] Integrar guardado/carga automático con `SaveManager` + menú de pausa.
- [ ] Primer pase de SFX (pasos, cartón, golpe pesado, tacho, beep de escáner, portón).

## Fase 3 — Nave Central (Sector B) y Robots
- [ ] Escena completa de `zone_02_main_hall.tscn` (también sucia/abandonada al abrir el portón).
- [ ] Nuevos tipos de paquetes: *Express* (tiempo límite), *Frágiles* y *Pallets*.
- [ ] Robots autónomos AGV (`NavigationAgent3D`) y múltiples muelles de carga.
- [ ] Cintas transportadoras elevadas conectando Galpón 1 ↔ Nave Central.

## Fase 4 — Parque Industrial y Pulido Final
- [ ] Patio exterior conectando 3–4 depósitos especializados + camiones en movimiento.
- [ ] Pasarela / torre de control elevada para admirar todo automatizado.
- [ ] Optimización de luces (`LightmapGI`), LODs y audio ambiente industrial limpio.
- [ ] Exportación de build de prueba en Windows/Linux.
