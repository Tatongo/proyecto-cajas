# Proyecto Cajas

Juego **incremental 3D en primera persona** hecho en **Godot 4.8** (estilo visual **Low-Poly Limpio Indie**).

Empezás comprando un depósito chico de una empresa de logística en quiebra: está lleno de basura, paquetes pendientes y cajas pesadas tiradas. Limpiás y despachás todo a mano (de a **1 objeto por vez**, con esfuerzo y caminata más lenta para cargas grandes), desbloqueás una **zorra física para 3 cajas**, renovás los galpones, instalás **cintas motorizadas, escáner láser, desviador clasificador y robots AGV**, y abrís portones enrollables hacia el **Sector B** y un **Parque Industrial exterior** con camiones y **Torre de Control / Mirador**.

---

## Cómo abrir y probar en tu PC

1. Cloná o actualizá el repositorio:
   ```bash
   git clone https://github.com/Tatongo/proyecto-cajas.git
   # o si ya lo tenés clonado:
   git pull origin main
   ```
2. Abrí **Godot 4.8** (Forward+ / Vulkan).
3. En el Project Manager tocá **Importar** → seleccioná `project.godot` en la raíz del repo → **Importar y Editar**.
4. Apretá **`F5`** para jugar la progresión completa (**Galpón 1 → Sector B → Parque Industrial**).

> Para probar una partida limpia sin cargar el guardado local (`user://save_data.json`), podés usar el botón **Reiniciar partida** en el menú (`Esc` / `Tab`) o pasar `-- --no-save` al ejecutar.

---

## Controles

| Acción | Tecla / Botón |
| :--- | :--- |
| Moverse | `W`, `A`, `S`, `D` |
| Correr (si no llevás carga pesada) | `Shift` |
| Saltar (si la carga lo permite) | `Espacio` |
| Interactuar / Levantar ítem (mantener para cargas pesadas) / Empujar zorra | `E` o `Click Izquierdo` |
| Soltar ítem en mano / Estacionar zorra | `G` o `Click Derecho` |
| Acción secundaria (sellar caja abierta / cargar o descargar caja en zorra) | `F` |
| Menú de gestión (pausa, estadísticas, volumen SFX, guardar/cargar/reiniciar) | `Esc` o `Tab` |

> **Nota técnica:** Los bindings de entrada se registran automáticamente en tiempo de ejecución desde [`src/autoload/input_bootstrap.gd`](src/autoload/input_bootstrap.gd) para evitar blobs serializados frágiles en `project.godot` entre versiones menores de Godot.

---

## Qué incluye esta versión (Fases 0 a 4)

- **Galpón 1 (`zone_01_small_warehouse.tscn`):** rescate inicial (6 basuras, 3 ítems sueltos, 4 envíos atrasados), remodelación de piso epoxi/LEDs, zorra física (`HandTruck` de 3 cajas con despacho/descarte en lote), línea de cinta + escáner láser (`+35%`) y robot `AGV-01`.
- **Sector B — Nave Central (`zone_02_main_hall.tscn`):** nave de 20m × 22m también abandonada al abrir el portón (8 basuras, 6 envíos atrasados incluyendo **Express**, **Frágil** y **Pallet Pesado**), remodelación, línea clasificadora con `SorterDiverter` que separa `EXPRESS` al muelle `x1.5`, flota `AGV-02/03` y portón `PARQUE EXTERIOR`.
- **Parque Industrial (`zone_03_industrial_park.tscn`):** patio asfaltado exterior con `Nave Express` y `Centro Robótico`, embellecimiento (8 árboles en canteros, cartel monumental y alumbrado), 2 camiones `CAJAS LOGÍSTICA` con bonus por lote y salida animada, `AGV-04/05`, y **Torre de Control / Mirador** con rampa caminable y terminal de resumen.
- **Audio procedural (12 `.wav` SFX):** pickup liviano/pesado, caída, basura, embalaje, cinta de sellado, beep de escáner, cobro, mejora, portón, pasos y bocina de camión (`AudioManager`).
- **HUD dinámico y menú de gestión:** objetivo sugerido, multiplicador, cantidad de AGVs, `% auto`, estado de zorra, guardado/carga JSON automático (`SaveManager`) y control de volumen maestro.

---

## Estructura de carpetas

```text
/
├── project.godot              # Configuración Godot 4.8 (Forward+, Jolt Physics)
├── icon.svg                   # Ícono low-poly del proyecto
├── docs/                      # Ignorado por Godot (.gdignore)
│   ├── GDD.md                 # Diseño de juego, economía y backlog futuro
│   ├── ARCHITECTURE.md        # Capas físicas, autoloads, señales y extensibilidad
│   ├── ART_DIRECTION.md       # Biblia visual (Opción 3: Low-Poly Limpio Indie)
│   ├── ROADMAP.md             # Hoja de ruta por fases
│   └── references/            # Referencia visual aprobada
├── assets/
│   ├── materials/             # Materiales PBR StandardMaterial3D (.tres)
│   ├── models/                # 15 modelos .glb (props, máquinas, camión, árboles, farolas)
│   ├── textures/              # Texturas PBR procedurales (concreto, asfalto, cintas, cajas)
│   └── audio/sfx/             # 12 efectos de sonido .wav
├── data/                      # Datos 100% desacoplados (.tres)
│   ├── items/                 # Basura, sueltos, chicos, medianos, pesados, Express, Frágil, Pallet
│   ├── upgrades/              # 12 mejoras (remodelaciones, zorra, automatización y expansiones)
│   └── zones/                 # zone_01, zone_02 y zone_03
└── src/
    ├── autoload/              # InputBootstrap, EventBus, AudioManager, EconomyManager, ProgressionManager, SaveManager
    ├── data_types/            # Clases Resource (CarryableData, UpgradeData, ZoneData)
    ├── player/                # Controlador FPS, raycast y CarryComponent
    ├── interaction/           # CarryableItem (RigidBody3D reusable con scan/fragilidad/claim AGV)
    ├── logistics/             # TrashBin, OpenShippingBox, ShippingDock, HandTruck, OrderSpawner
    ├── automation/            # BaseMachine, ConveyorBelt, AutoScanner, SorterDiverter, AGVRobot, DeliveryTruck
    ├── world/                 # BuildPad, ShutterGate, UpgradeActivator, ParkTerminal, WarehouseZone, Main y zonas/
    └── ui/                    # HUD dinámico y PauseMenu (gestión, volumen y guardado)
```

---

## Documentación

- [Diseño de Juego (`docs/GDD.md`)](docs/GDD.md)
- [Arquitectura Técnica (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Dirección de Arte (`docs/ART_DIRECTION.md`)](docs/ART_DIRECTION.md)
- [Hoja de Ruta (`docs/ROADMAP.md`)](docs/ROADMAP.md)
