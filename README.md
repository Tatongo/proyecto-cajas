# Proyecto Cajas — v0.9.2 Beta

Juego **incremental 3D en primera persona** hecho en **Godot 4.8** (estilo **Low-Poly Limpio Indie**), pensado tanto para una **campaña titánica en solitario (`6–10h`)** como para **cooperativo ENet de 2 a 4 jugadores (`~3h` con amigos)**.

Empezás en un galpón chico de una empresa logística en quiebra y expandís tu operación por **9 sectores continuos procedurales** (`5784 m²` totales) hasta el **Parque Industrial Exterior** con camiones y **Torre de Control / Mirador**. Cada partida genera una **semilla determinista (`run_seed`)**: la **superficie exacta (`m²`)** y las **cantidades por balanceo** son fijas, pero la **forma de cada galpón** (`Rectángulo`, `Ancho`, `Forma L`, `Forma T`, `Alas Dobles`, `Escalonado Z`) y el **orden/ubicación inicial** de estaciones, racks y paquetes cambian semi-aleatoriamente.

---

## Cómo abrir y probar en tu PC

1. Cloná o actualizá el repositorio:
   ```bash
   git clone https://github.com/Tatongo/proyecto-cajas.git
   # o si ya lo tenés clonado:
   git pull origin main
   ```
2. Abrí **Godot 4.8** (Forward+ / Vulkan).
3. En el Project Manager tocá **Importar** → seleccioná `project.godot` → **Importar y Editar**.
4. Apretá **`F5`** para jugar.

> Opcionales por línea de comandos: `-- --no-save` (ignora guardado previo), `-- --seed=123456` (carga una semilla específica) y `-- --titanic` (arranca en modo Titánica `3x` carga).

---

## Controles

| Acción | Tecla / Botón |
| :--- | :--- |
| Moverse | `W`, `A`, `S`, `D` |
| Correr (si la carga lo permite) | `Shift` |
| Saltar (si la carga lo permite) | `Espacio` |
| Interactuar / Levantar ítem / Empujar zorra / Subir al autoelevador | `E` o `Click Izquierdo` |
| Soltar ítem / Estacionar zorra / Bajar del autoelevador / Cargar tiro (mantener) | `G` o `Click Derecho` |
| Acción secundaria (sellar caja abierta / subir o bajar horquilla) | `F` |
| Escáner de mano portátil (`x1.25`, `x1.35` con AutoScanner) | `R` |
| Ping 3D cooperativo (visible para todo el equipo) | `Q` |
| Plano / Minimapa interactivo de las 9 zonas y peers | `M` |
| Menú de gestión (Co-op, audio/ambiente, FOV, sensibilidad, calidad, Prestigio, Guardar v5) | `Esc` o `Tab` |

---

## Qué incluye v0.9.2 Beta

- **9 zonas continuas procedurales** (`zone_01`..`zone_09`, `5784 m²` exactos por semilla) con formas `L/T/Alas/Z`, puente aéreo inter-zona `TRANSFER →` y 3 variantes de Parque Exterior.
- **Multijugador Co-op ENet Host-Authoritative (2–4 jugadores, puerto `24567`):** lobby en `[Tab]`, sincronización instantánea por `run_seed` (cero tráfico de geometría), avatares low-poly con casco y chaleco de color, pings `[Q]`, eventos sincronizados y locks de propiedad.
- **Modo Titánica (`6–10h` solo / `~3h` co-op):** `3x` basura/pedidos/backlogs, costos `2.8x` y persistencia parcial de ítems limpiados.
- **Vehículos, herramientas y mecánicas activas:** `HandTruck` (3 cajas), **`Forklift` eléctrico conducible** (4 pallets/maquinaria sin lentitud + mástil `[F]`), escáner `[R]`, lanzamiento cargado (`[G]`/RMB), SLA `EXPRESS`, degradación térmica `FRÍO` y daño físico `FRÁGIL`.
- **Automatización inteligente:** **39 mejoras**, **18 robots AGV** con pathfinding **BFS** esquivando racks y cintas, **2 operarios IA contratables** (`G1` y `SD`) que limpian/embalan/despachan solos, y **eventos de demanda en vivo** (*Hot Sale x1.50*, *Cyber Monday x2.00*, *Inspección Aduana x1.35*, *Ola Express x1.65*).
- **Audio ambiente y ajustes:** 12 SFX `.wav` + 2 pistas ambiente loopeables (`ambience_hum.wav` interior / `ambience_park.wav` exterior), sliders de SFX/Ambiente/FOV/Sensibilidad, perfiles gráficos (`Bajo / Medio / Alto`), **Prestigio (`Nueva Sucursal +50%`)** al completar el 100% y `SaveManager` v5.

---

## Documentación

- [Hoja de Ruta 0.5 → 1.0 (`docs/ROADMAP.md`)](docs/ROADMAP.md)
- [Diseño de Juego (`docs/GDD.md`)](docs/GDD.md)
- [Arquitectura Técnica (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Dirección de Arte (`docs/ART_DIRECTION.md`)](docs/ART_DIRECTION.md)
