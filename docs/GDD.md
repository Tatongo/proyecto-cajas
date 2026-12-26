# Game Design Document (GDD) — Proyecto Cajas (v0.6.1 Alpha)

## 1. Visión y Fantasía

**Proyecto Cajas** es un juego **incremental 3D en primera persona** (Godot 4.8) sobre rescatar una empresa logística en quiebra y transformarla en un complejo de **9 sectores continuos** completamente automatizado.

Cada partida usa una **semilla determinista (`run_seed`)**: la **superficie exacta (`m²`)** y las **cantidades de basura/ítems/envíos** se mantienen fijas por balanceo, pero las **formas y medidas** de los galpones (`Rectángulo`, `Ancho`, `Forma L-Izq`, `Forma L-Der`, `Forma T`, `Alas Dobles`, `Escalonado Z`) y la **ubicación/orden inicial** de estaciones, racks y objetos cambian semi-aleatoriamente en cada nueva partida.

---

## 2. Las 9 Zonas (Superficie Fija + Forma Semi-Aleatoria)

| # | ID | Sector | Área fija | Basura | Sueltos | Backlog | AGVs | Especial |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| 1 | `zone_01` | Galpón 1 — Rescate Inicial | `168 m²` | 6 | 3 | 4 | 1 (`AGV-01`) | Zorra física (3 cajas) |
| 2 | `zone_02` | Sector B — Nave Central | `360 m²` | 8 | 0 | 6 | 2 (`AGV-02..03`) | Desviador `EXPRESS x1.5` |
| 3 | `zone_03` | Sector C — Cadena de Frío | `400 m²` | 8 | 0 | 6 | 2 (`AGV-04..05`) | `Paquete Refrigerado` (`FRÍO -18°C`) |
| 4 | `zone_04` | Sector D — Taller E-Commerce | `440 m²` | 10 | 4 | 7 | 2 (`AGV-06..07`) | Mesa de embalaje + envíos mixtos |
| 5 | `zone_05` | Sector E — Carga Pesada | `520 m²` | 10 | 0 | 8 | 2 (`AGV-08..09`) | `Maquinaria Pesada` (`38 kg`) + asistencia |
| 6 | `zone_06` | Sector F — Aduana y Devoluciones | `560 m²` | 12 | 0 | 8 | 2 (`AGV-10..11`) | `Carga de Aduana` |
| 7 | `zone_07` | Sector G — Cross-Docking Express | `640 m²` | 12 | 0 | 9 | 2 (`AGV-12..13`) | Desviador `EXPRESS x1.5` |
| 8 | `zone_08` | Sector H — Mega Centro Robótico | `720 m²` | 14 | 0 | 10 | 3 (`AGV-14..16`) | Desviador `EXPRESS` + trío AGV |
| 9 | `zone_09` | Parque Industrial Exterior | `1976 m²` | 0 | 0 | 0 | 2 (`AGV-17..18`) | 3 variantes (`CLASSIC/MIRRORED/STAGGERED`), 2 camiones y Mirador |

**Totales de campaña v0.6.1:** **9 zonas**, **36 mejoras**, **11 tipos de ítems**, **18 robots AGV** y **2 camiones** `CAJAS LOGÍSTICA`.

---

## 3. Loop y Físicas de Carga

- **1 objeto por vez a mano** (con tiempo de levante y lentitud según peso en `CarryableData`), hasta desbloquear la **zorra física** (`HandTruck`, 3 cajas, velocidad `100%`, despacho/descarte en lote).
- **11 tipos de ítems (`data/items/*.tres`):** `trash_cardboard`, `loose_item_small`, `parcel_small_a`, `parcel_medium_b`, `crate_heavy`, `parcel_express`, `parcel_fragile`, `crate_pallet_heavy`, `parcel_cold` (`$110`), `parcel_customs` (`$220`) y `crate_machinery` (`$320`, `38 kg`).
- **Automatización física:** `ConveyorBelt` + `AutoScanner` (`+35%` por paquete escaneado) + `SorterDiverter` (`EXPRESS x1.5`) + flota `AGVRobot` + `DeliveryTruck` con bonus por lote.
- **Rejugabilidad por semilla:** cada `"Nueva Partida (Nueva Semilla)"` genera otro complejo completo conservando la misma área total (`5784 m²`) y exactas cantidades de balanceo.

---

## 4. Roadmap Completo

Ver el desglose detallado de **v0.5 Alpha → v0.6.x → v0.7.x → v0.8.x → v0.9.x → v1.0.0** en [`docs/ROADMAP.md`](ROADMAP.md).
