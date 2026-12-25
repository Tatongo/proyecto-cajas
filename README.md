# Proyecto Cajas

Juego **incremental 3D en primera persona** hecho en **Godot 4.8** (estilo visual **Low-Poly Limpio Indie**).

Empezás comprando un depósito chico de una empresa de logística en quiebra: está lleno de basura, paquetes pendientes y cajas pesadas tiradas. Limpiás y despachás todo a mano (de a **1 objeto por vez**, con esfuerzo y caminata más lenta para cargas grandes), renovás el galpón y vas abriendo portones enrollables hacia naves más grandes hasta construir un **parque industrial automatizado y reluciente**.

---

## Cómo abrir y probar en tu PC

1. Cloná el repositorio:
   ```bash
   git clone https://github.com/Tatongo/proyecto-cajas.git
   ```
2. Abrí **Godot 4.8** (Forward+ / Vulkan).
3. En el Project Manager tocá **Importar** → seleccioná `project.godot` en la raíz del repo → **Importar y Editar**.
4. Apretá **`F5`** para correr el prototipo jugable del **Galpón 1 (Fase 1)**.

---

## Controles

| Acción | Tecla / Botón |
| :--- | :--- |
| Moverse | `W`, `A`, `S`, `D` |
| Correr (si no llevás carga pesada) | `Shift` |
| Saltar (si la carga lo permite) | `Espacio` |
| Interactuar / Levantar ítem (mantener para cajas pesadas) | `E` o `Click Izquierdo` |
| Soltar ítem en mano | `G` o `Click Derecho` |
| Acción secundaria (ej. sellar caja de envío abierta) | `F` |
| Liberar / recapturar el mouse | `Esc` (click en la ventana para volver) |

> **Nota técnica:** Los bindings de entrada se registran automáticamente en tiempo de ejecución desde [`src/autoload/input_bootstrap.gd`](src/autoload/input_bootstrap.gd) para evitar blobs serializados frágiles en `project.godot` entre versiones menores de Godot.

---

## Estructura de carpetas

```text
/
├── project.godot              # Configuración Godot 4.8 (Forward+, Jolt Physics)
├── icon.svg                   # Ícono low-poly del proyecto
├── docs/                      # Ignorado por Godot (.gdignore)
│   ├── GDD.md                 # Diseño de juego, economía y espacio para nuevas ideas
│   ├── ARCHITECTURE.md        # Capas físicas, autoloads, señales y extensibilidad
│   ├── ART_DIRECTION.md       # Biblia visual (Opción 3: Low-Poly Limpio Indie)
│   ├── ROADMAP.md             # Hoja de ruta por fases
│   └── references/            # Referencia visual aprobada
├── assets/
│   ├── materials/             # Materiales base StandardMaterial3D (.tres)
│   ├── models/                # Modelos .glb/.gltf (listo para Blender)
│   ├── textures/
│   └── audio/                 # sfx/ y ambience/
├── data/                      # Datos 100% desacoplados (.tres)
│   ├── items/                 # Basura, ítems sueltos, paquetes y cajas pesadas
│   ├── upgrades/              # Remodelaciones, herramientas y expansiones
│   └── zones/                 # Definición de cada galpón / nave
└── src/
    ├── autoload/              # InputBootstrap, EventBus, EconomyManager, ProgressionManager, SaveManager
    ├── data_types/            # Clases Resource (CarryableData, UpgradeData, ZoneData)
    ├── player/                # Controlador FPS, raycast y CarryComponent (1 ítem + peso)
    ├── interaction/           # CarryableItem (RigidBody3D reusable)
    ├── logistics/             # TrashBin, OpenShippingBox, ShippingDock, OrderSpawner
    ├── automation/            # BaseMachine y ConveyorBelt (base lista para Fase 2)
    ├── world/                 # BuildPad, ShutterGate, WarehouseZone, Main y zonas/
    └── ui/                    # HUD mínimo, barra de esfuerzo y notificaciones
```

---

## Documentación

- [Diseño de Juego (`docs/GDD.md`)](docs/GDD.md)
- [Arquitectura Técnica (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Dirección de Arte (`docs/ART_DIRECTION.md`)](docs/ART_DIRECTION.md)
- [Hoja de Ruta (`docs/ROADMAP.md`)](docs/ROADMAP.md)
