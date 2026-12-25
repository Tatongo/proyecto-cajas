# Dirección de Arte — Opción 3: Low-Poly Limpio Indie

Referencia visual principal aprobada:

![Referencia Visual Opción 3](references/style_reference_option3.jpg)

---

## 1. Sensación Visual

- **Estilo:** Low-poly limpio y estilizado (siluetas claras, biseles suaves, colores bien diferenciados e iluminación cálida equilibrada).
- **Objetivo emocional:** Arrancar en un galpón desordenado pero **legible y agradable de mirar**, para que la transformación hacia un centro logístico ordenado, brillante y automatizado sea súper gratificante.
- **Claves de lectura instantánea:**
  - Los elementos interactivos y estaciones se distinguen por color (tacho **verde**, racks **azul/naranja**, despacho **verde esmeralda**, mejoras **azul/ámbar**).
  - La suciedad y el desgaste inicial se comunican con concreto más gris/opaco, basura tirada y luz algo tenue; al remodelar, el piso se vuelve epoxi claro satinado y la iluminación sube en calidez y brillo.

---

## 2. Paleta de Colores (Hex)

| Elemento | Material `.tres` | Color Hex | Notas |
| :--- | :--- | :--- | :--- |
| Concreto sucio (inicio) | `mat_concrete_dirty.tres` | `#A6A39B` | Roughness `0.92`, opaco |
| Concreto limpio (remodelado) | `mat_concrete_clean.tres` | `#D8DCE0` | Roughness `0.42`, ligero brillo |
| Paredes del galpón | `mat_wall_warehouse.tres` | `#D2CEC3` | Neutro cálido para no competir |
| Líneas de seguridad | `mat_hazard_yellow.tres` | `#E6B830` | Amarillo vial legible |
| Parantes de racks | `mat_rack_blue.tres` | `#2B6CB0` | Metálico suave (`0.25`) |
| Vigas de racks | `mat_rack_orange.tres` | `#DD6B20` | Contraste cálido clásico de depósito |
| Contenedor de basura | `mat_dumpster_green.tres` | `#387D4B` | Verde industrial clásico |
| Portón enrollable | `mat_shutter_metal.tres` | `#8E969E` | Acero mate (`0.5` metallic) |
| Cartón liviano | `mat_cardboard_light.tres` | `#CFA26B` | Paquetes chicos/medianos |
| Cartón pesado / cajón | `mat_cardboard_heavy.tres` | `#9F7343` | Cajas pesadas y robustas |
| Basura / cartón roto | `mat_trash_dark.tres` | `#525860` | Contraste oscuro contra el piso |
| Zona de despacho | `mat_dispatch_zone.tres` | `#2E8555` | Con ligera emisión para lectura clara |

---

## 3. Escala y Métricas Modulares

- **1 unidad Godot = 1 metro.**
- **Jugador FPS:** altura total `1.75 m`, radio de cápsula `0.35 m`, cámara a `y = 1.55 m`.
- **Galpón 1 (interior):** `12 m` ancho × `14 m` largo × `4.6 m` alto.
- **Portón enrollable (`ShutterGate`):** abertura de `4.2 m` ancho × `3.8 m` alto.
- **Módulo de estantería:** bahía de `2.4 m` de largo × `1.0 m` de profundidad × `3.0 m` de alto.
- **Paquetes:** `SMALL` ~`0.3–0.45 m`, `MEDIUM` ~`0.55–0.65 m`, `HEAVY` ~`0.85 m`.

---

## 4. Iluminación en Godot 4.8 (Forward+)

- Combinar `DirectionalLight3D` suave (representando entrada de luz por ventanales altos / clerestory) con `OmniLight3D` cálidos en el techo.
- `WorldEnvironment` con cielo procedural cálido, tonemap ACES/Filmic suave y `ssao_enabled = true` ligero para marcar esquinas y contacto de cajas con el suelo.
- Evitar exceso de luces con sombras dinámicas cuando el parque industrial crezca (usar sombras solo en la direccional y luces héroe, o `LightmapGI` al final).

---

## 5. Checklist de Exportación Blender → `.glb`

Cuando se reemplacen los bloques prototipo por modelos finales en `assets/models/`:

1. Aplicar escala (`Ctrl+A → Scale`) y rotación antes de exportar (`1 unit = 1 m`).
2. Orientar el frente del objeto hacia `-Z` (estándar Godot) y el pivote en la base (`Y = 0`).
3. Reutilizar la paleta mediante materiales compartidos o un *color palette atlas* chico para minimizar draw calls.
4. Nombrar colisiones simples con sufijo `-colonly` o armar `CollisionShape3D` primitivos en Godot para mejor rendimiento con Jolt.
