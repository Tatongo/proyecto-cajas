# Game Design Document (GDD) — Proyecto Cajas (v0.9.2 Beta)

## 1. Visión y Fantasía

**Proyecto Cajas** es un juego **incremental 3D en primera persona** (Godot 4.8) sobre rescatar una empresa logística en quiebra y transformarla en un complejo de **9 sectores continuos** completamente automatizado, con soporte **Solo Titánico (`6–10h`)** y **Co-op ENet (`2–4` amigos, `~3h`)**.

Cada partida usa una **semilla determinista (`run_seed`)**: la **superficie exacta (`m²`)** y las **cantidades de basura/ítems/envíos** se mantienen fijas por balanceo, pero las **formas y medidas** de los galpones (`Rectángulo`, `Ancho`, `Forma L-Izq`, `Forma L-Der`, `Forma T`, `Alas Dobles`, `Escalonado Z`) y la **ubicación/orden inicial** de estaciones, racks y objetos cambian semi-aleatoriamente en cada nueva partida.

---

## 2. Las 9 Zonas (Superficie Fija + Forma Semi-Aleatoria)

| # | ID | Sector | Área fija | Basura | Sueltos | Backlog | AGVs | Especial |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| 1 | `zone_01` | Galpón 1 — Rescate Inicial | `168 m²` | 6 | 3 | 4 | 1 (`AGV-01`) | Zorra física (3 cajas) + `Operario Ayudante G1` |
| 2 | `zone_02` | Sector B — Nave Central | `360 m²` | 8 | 0 | 6 | 2 (`AGV-02..03`) | Desviador `EXPRESS x1.5` |
| 3 | `zone_03` | Sector C — Cadena de Frío | `400 m²` | 8 | 0 | 6 | 2 (`AGV-04..05`) | `Paquete Refrigerado` (`FRÍO -18°C`) con degradación térmica |
| 4 | `zone_04` | Sector D — Taller E-Commerce | `440 m²` | 10 | 4 | 7 | 2 (`AGV-06..07`) | Mesa embalaje + `Operario E-Commerce SD` |
| 5 | `zone_05` | Sector E — Carga Pesada | `520 m²` | 10 | 0 | 8 | 2 (`AGV-08..09`) | **Autoelevador Eléctrico conducible** (4 pallets) + `Maquinaria` (`38 kg`) |
| 6 | `zone_06` | Sector F — Aduana y Devoluciones | `560 m²` | 12 | 0 | 8 | 2 (`AGV-10..11`) | `Carga de Aduana` |
| 7 | `zone_07` | Sector G — Cross-Docking Express | `640 m²` | 12 | 0 | 9 | 2 (`AGV-12..13`) | Desviador `EXPRESS x1.5` |
| 8 | `zone_08` | Sector H — Mega Centro Robótico | `720 m²` | 14 | 0 | 10 | 3 (`AGV-14..16`) | Desviador `EXPRESS` + trío AGV |
| 9 | `zone_09` | Parque Industrial Exterior | `1976 m²` | 0 | 0 | 0 | 2 (`AGV-17..18`) | 3 variantes (`CLASSIC/MIRRORED/STAGGERED`), 2 camiones y Mirador |

**Totales de campaña v0.9.2:** **9 zonas (`5784 m²`)**, **39 mejoras**, **11 tipos de ítems**, **18 robots AGV** con pathfinding BFS, **2 operarios IA contratables**, **1 autoelevador conducible**, **1 zorra física** y **2 camiones** `CAJAS LOGÍSTICA`.

---

## 3. Loop, Mecánicas Activas y Rejugabilidad

- **Carga física de 1 ítem:** esfuerzo de levante y velocidad proporcional al peso (`CarryableData`), más lanzamiento cargado (`[G]`/`RMB`) para pasar cajas livianas.
- **Escáner portátil `[R]`:** otorga `x1.25` al escanear a mano (`x1.35` con `AutoScanner`).
- **Condiciones activas:** SLA temporal en `EXPRESS` (`+30%`), decaimiento térmico en `FRÍO` (`+25%`) y daño por impacto/lanzamiento en `FRÁGIL`.
- **Eventos de Demanda en vivo:** *Hot Sale* (`x1.50`), *Cyber Monday* (`x2.00`), *Inspección Aduana* (`x1.35`) y *Ola Express* (`x1.65`), mostrados en banner dorado HUD y replicados por red.
- **Operarios IA (`G1` y `SD`):** ayudan en solitario (especialmente en modo **Titánica**) priorizando basura → productos sueltos → despacho.
- **Prestigio (`Nueva Sucursal`):** al completar **`39/39 (100%)`**, el jugador puede abrir una nueva sucursal en otra semilla con **+50% permanente acumulable (`P1 x1.50`, `P2 x2.00`, ...)**.

---

## 4. Escala Titánica (6–10h Solo / ~3h Co-op) y Multijugador

- **Modo Estándar:** curva ágil para sesiones cortas y pruebas rápidas.
- **Modo Titánica (`--titanic` o `[Tab]`):** `3x` volumen de basura/productos/backlog y costos `2.8x`, con persistencia parcial (`SaveManager` v5) para retomar a lo largo de varias sesiones.
- **Multijugador Co-op (2–4 amigos, ENet):** lobby integrado en `[Tab]`, pings 3D (`[Q]`), minimapa con colores por jugador (`[M]`), economía compartida y sincronización instantánea por `run_seed`.

Ver el estado del roadmap hasta **v1.0.0** en [`docs/ROADMAP.md`](ROADMAP.md).
