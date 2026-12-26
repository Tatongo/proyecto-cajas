# Proyecto Cajas — v0.6.1 Alpha

Juego **incremental 3D en primera persona** hecho en **Godot 4.8** (estilo **Low-Poly Limpio Indie**).

Empezás en un galpón chico de una empresa logística en quiebra y expandís tu operación a través de **9 sectores continuos** hasta un **Parque Industrial exterior** con camiones y **Torre de Control / Mirador**. Cada partida genera una **semilla determinista (`run_seed`)**: la **superficie exacta (`m²`)** y las **cantidades por balanceo** son fijas, pero la **forma de cada galpón** (`Rectángulo`, `Ancho`, `Forma L`, `Forma T`, `Alas Dobles`, `Escalonado Z`) y el **orden/ubicación inicial** de estaciones, racks y paquetes cambian semi-aleatoriamente.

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

> Opcionales por línea de comandos: `-- --no-save` (ignora guardado previo) y `-- --seed=123456` (carga una semilla específica).

---

## Controles

| Acción | Tecla / Botón |
| :--- | :--- |
| Moverse | `W`, `A`, `S`, `D` |
| Correr (si la carga lo permite) | `Shift` |
| Saltar (si la carga lo permite) | `Espacio` |
| Interactuar / Levantar ítem (mantener en cargas pesadas) / Empujar zorra | `E` o `Click Izquierdo` |
| Soltar ítem en mano / Estacionar zorra | `G` o `Click Derecho` |
| Acción secundaria (sellar caja abierta / cargar o descargar en zorra) | `F` |
| Menú de gestión (estadísticas 9 zonas, semilla, volumen SFX, guardar/cargar, nueva semilla) | `Esc` o `Tab` |

---

## Novedades de v0.6.1 Alpha

- **9 zonas continuas procedurales** (`zone_01`..`zone_09`): Galpón 1 (`168 m²`), Sector B (`360 m²`), Cadena de Frío (`400 m²`), Taller E-Commerce (`440 m²`), Carga Pesada (`520 m²`), Aduana (`560 m²`), Cross-Docking Express (`640 m²`), Mega Centro Robótico (`720 m²`) y Parque Industrial Exterior (`1976 m²`).
- **Superficie fija + forma semi-aleatoria + orden inicial aleatorio** (cantidades exactas por balanceo) con persistencia de semilla en `SaveManager` v3.
- **3 nuevos tipos de carga con texturas PBR propias:** `Paquete Refrigerado` (`FRÍO -18°C`), `Carga de Aduana` y `Maquinaria Pesada` (`38 kg`).
- **36 mejoras**, **18 robots AGV (`AGV-01..18`)**, **2 camiones** `CAJAS LOGÍSTICA`, **12 SFX `.wav`** y zorra física de 3 cajas.
- **Plan completo `v0.5 Alpha → v1.0.0`** en [`docs/ROADMAP.md`](docs/ROADMAP.md).

---

## Documentación

- [Hoja de Ruta 0.5 → 1.0 (`docs/ROADMAP.md`)](docs/ROADMAP.md)
- [Diseño de Juego (`docs/GDD.md`)](docs/GDD.md)
- [Arquitectura Técnica (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Dirección de Arte (`docs/ART_DIRECTION.md`)](docs/ART_DIRECTION.md)
