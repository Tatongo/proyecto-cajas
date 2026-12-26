# Hoja de Ruta — Proyecto Cajas (0.5 Alpha → 1.0.0)

> Re-clasificamos el hito anterior (`eeacfb7`, 3 zonas estáticas) como **v0.5 Alpha**. Este roadmap organiza el camino completo hacia **v1.0.0** con versiones y subversiones concretas.

---

## v0.5 Alpha — Vertical Slice de 3 Zonas Base ✅ *(commit `eeacfb7`)*
- [x] **0.5.0:** Jugador FPS (`WASD`, `Shift`, `Espacio`), carga física estricta de 1 ítem con esfuerzo/peso, `TrashBin`, `OpenShippingBox`, `ShippingDock`, `OrderSpawner`, `BuildPad`, `ShutterGate`, HUD base y estilo **Opción 3: Low-Poly Limpio Indie**.
- [x] **0.5.1:** Zorra física (`HandTruck` de 3 cajas), `AudioManager` + 12 `.wav` SFX, `ConveyorBelt`, `AutoScanner`, `SorterDiverter`, `AGVRobot` (01–05), `DeliveryTruck`, `PauseMenu` (`Esc`/`Tab`) y `SaveManager` v2.
- [x] **0.5.2:** 3 zonas estáticas (`Galpón 1` → `Sector B` → `Parque Industrial + Mirador`), verificadas 28/28 en Godot 4.8 Forward+.

---

## v0.6 Alpha — Expansión Procedural a 9 Zonas (Superficie Fija) 🚧 *(En curso)*
- [x] **0.6.0:** Arquitectura de generación procedural determinista por semilla (`run_seed` + `SaveManager` v3): [`ZoneLayoutGenerator`](../src/world/procedural/zone_layout_generator.gd) mantiene la **superficie exacta en `m²`** de cada nave mientras varía semi-aleatoriamente su forma y medidas (`Rectángulo`, `Ancho`, `Forma L-Izq`, `Forma L-Der`, `Forma T`, `Alas Dobles`, `Escalonado Z`, y 3 variantes de Parque Exterior).
- [x] **0.6.1:** **9 zonas continuas** (`zone_01`..`zone_09`), orden y ubicación inicial aleatoria de estaciones/racks/basura/ítems respetando **cantidades exactas por balanceo**, **3 nuevos tipos de carga** (`Refrigerado`, `Aduana`, `Maquinaria Pesada`), **36 mejoras**, **18 AGVs**, `HUD` con semilla/forma/`m²`, `PauseMenu` con `"Nueva Partida (Nueva Semilla)"` y flag `--seed=N`.
- [ ] **0.6.2:** Cintas transportadoras elevadas / túneles conectando físicamente zonas consecutivas (`G1 ↔ SB ↔ ... ↔ PK`) + vista minimapa / plano de las 9 formas de la semilla actual en el menú de gestión.

---

## v0.7 Alpha — Profundidad Logística y Vehículos
- [ ] **0.7.0:** Escáner de mano portátil (apuntar y escanear etiquetas manualmente con beep + bonus antes de los arcos láser) y manifiestos de pedido.
- [ ] **0.7.1:** **SLA / Temporizadores** en envíos `EXPRESS`, **cadena de frío** (`parcel_cold` pierde bonus si tarda demasiado afuera) y **daño medido** en `FRÁGIL` por impactos reales de física.
- [ ] **0.7.2:** **Autoelevador / transpaleta conducible** para mover pallets y `Maquinaria Pesada` (`38 kg`) sin penalización de velocidad.

---

## v0.8 Beta — Automatización Avanzada, IA y Eventos
- [ ] **0.8.0:** Navegación `NavigationAgent3D` horneada dinámicamente por semilla (evitación real de paredes, pilares, racks y otros AGVs en formas L/T/Z/Alas).
- [ ] **0.8.1:** Brazos robóticos de embalaje, cintas curvas/bifurcadoras configurables y **colocación libre en grilla** (`ghost preview`) dentro de cada nave.
- [ ] **0.8.2:** **Operarios NPC contratables** (limpieza, acarreo y muelles) + eventos de demanda (*Hot Sale*, *Cyber Monday*, *Fiestas*) con picos de volumen y multiplicadores.

---

## v0.9 Beta — Pulido Visual, Audio Inmersivo y Rendimiento
- [ ] **0.9.0:** Audio ambiente industrial por zona (zumbido fluorescente viejo → silencio limpio al remodelar, frío en Sector C, exterior con viento/camiones en Parque), SFX de impacto por material y música opcional.
- [ ] **0.9.1:** Culling/streaming inteligente de zonas lejanas, sombras optimizadas, perfiles gráficos (`Bajo/Medio/Alto`), tutorial contextual no intrusivo y accesibilidad (FOV, sensibilidad de mouse, remapeo de teclas).
- [ ] **0.9.2:** **Prestigio / Segunda Sucursal Regional**, logros internos, estadísticas históricas (ingresos/min, eficiencia por sector) y balance económico final con playtest completo.

---

## v1.0.0 — Lanzamiento Estable
- [ ] Suite completa de QA manual + E2E multi-semilla sin regresiones.
- [ ] Builds exportadas y probadas para **Windows (`.exe`)** y **Linux**.
- [ ] Guía rápida en-juego, créditos y estabilidad de guardado con migración de versiones.
