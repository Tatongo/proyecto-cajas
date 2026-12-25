# Game Design Document (GDD) — Proyecto Cajas

## 1. Visión y Fantasía

**Proyecto Cajas** es un juego **incremental 3D en primera persona** (Godot 4.8) sobre rescatar una empresa logística en quiebra.

El jugador arranca dentro de un **galpón chico y hecho un desastre**, lleno de cartones rotos, ítems sueltos y envíos atrasados. No hay magia ni menús planos que resuelvan todo desde el inicio: **limpiás y cargás cada cosa con tus propias manos**. Con el dinero que ganás, remodelás cada depósito, comprás la **zorra física de 3 cajas**, instalás **automatización física real** (cintas, escáner láser, desviador y flota AGV), y abrís portones enrollables hacia el **Sector B** y el **Parque Industrial exterior** hasta contemplar toda la operación desde la **Torre de Control / Mirador**.

---

## 2. Loop de Juego Completo

1. **Etapa de Rescate (Galpón 1 — Quiebra):**
   - Tirar basura y cartones rotos al contenedor verde (`TrashBin`).
   - Embalar ítems sueltos dentro de cajas abiertas (`OpenShippingBox`) y sellarlas con `F`.
   - Levantar y despachar los paquetes atrasados (`is_backlog_order = true`) en la `Zona de Despacho`.
2. **Operación y Automatización del Galpón 1:**
   - Renovás piso epoxi/LEDs (`+25%`), desbloqueás la **zorra física** (3 cajas por viaje, velocidad `100%`), instalás **cinta + escáner láser** (`+35%` por paquete escaneado) y desplegás **`AGV-01`**.
3. **Expansión — Sector B (Nave Central 20m × 22m):**
   - Al limpiar el Galpón 1 y abrir el portón `SECTOR B`, encontrás una nave más grande también sucia (8 basuras, 6 envíos atrasados incluyendo **Express**, **Frágil** y **Pallet Pesado**).
   - Remodelás el Sector B (`+30%`), activás la **línea clasificadora con desviador** (separa `EXPRESS` hacia el muelle `x1.5`) y sumás la flota **`AGV-02/03`**.
4. **Parque Industrial Exterior y Mirador:**
   - Al abrir `PARQUE EXTERIOR`, accedés al patio asfaltado con dos naves especializadas (**Nave Express** y **Centro Robótico**).
   - Embellecés el patio (árboles, canteros, cartel monumental y alumbrado, `+25%`), encendés la **Nave Express** (`+35%`, cinta + escáner + camión `EXPRESS`) y el **Centro Robótico** (`+50%`, `AGV-04/05` + camión `CARGA`).
   - Subís por la rampa a la **Torre de Control / Mirador** para consultar el resumen global y admirar los 5 AGVs, cintas y camiones funcionando solos.

---

## 3. Reglas Físicas y Táctiles de Carga

- **Capacidad inicial de 1 solo objeto en mano:** No se puede levantar nada más hasta soltar el ítem, tirarlo al contenedor, guardarlo en una caja abierta o cargarlo en la zorra.
- **Zorra física (`HandTruck`):** Tras comprarla (`$180`), permite apilar hasta **3 cajas** (`F`), empujarlas a velocidad normal (`E`), estacionar (`G`) y despachar o descartar todo el lote de un toque.
- **Categorías (`CarryableData`):**
  - `TRASH` (Basura): va al contenedor verde (`$5` c/u).
  - `LOOSE_PRODUCT` (Producto suelto): entra en `OpenShippingBox`.
  - `SEALED_PACKAGE` (Paquete sellado): listo para despachar en `ShippingDock` (también acepta `EXPRESS`, `FRÁGIL` y `PALLET PESADO`).
- **Esfuerzo y peso (`SizeTier`):**
  - `SMALL`: agarre instantáneo, movilidad casi intacta.
  - `MEDIUM`: breve tiempo de levantamiento, leve reducción de velocidad.
  - `HEAVY` / `BULKY`: requiere mantener `E`, caminata lenta, sin sprint ni salto; las mejoras de zorra alivian el esfuerzo y la velocidad.

---

## 4. Economía y las 12 Mejoras (`data/upgrades/*.tres`)

| Zona | Mejora | Costo | Efecto |
| :--- | :--- | ---: | :--- |
| Galpón 1 | Renovar piso y luces LED | `$120` | Epoxi limpio + LEDs (`+25%` ganancias) |
| Galpón 1 | Zorra / asistencia de carga | `$180` | Desbloquea `HandTruck` (3 cajas) y alivia cargas pesadas |
| Galpón 1 | Cinta + Escáner Láser (G1) | `$220` | Cinta motorizada + arco láser (`+35%` por paquete escaneado) |
| Galpón 1 | Robot AGV-01 (G1) | `$320` | 1 robot autónomo en Galpón 1 (requiere Cinta G1) |
| Galpón 1 | Abrir Portón SECTOR B | `$300` | Abre la Nave Central (requiere backlog G1 limpio) |
| Sector B | Renovar Sector B | `$450` | Epoxi + LEDs en Nave Central (`+30%` ganancias) |
| Sector B | Línea Clasificadora (Sector B) | `$600` | Cinta doble + escáner + desviador hacia muelle Express `x1.5` |
| Sector B | Flota AGV-02 y 03 (Sector B) | `$850` | 2 robots autónomos (requiere Línea Clasificadora) |
| Sector B | Abrir PARQUE EXTERIOR | `$1200` | Levanta portón trasero al Parque Industrial |
| Parque | Parque Verde y Señalética | `$1000` | 8 árboles en canteros y cartel monumental (`+25%` ganancias) |
| Parque | Activar Nave Express + Camión | `$1500` | Cinta/escáner Express + camión automático (`+35%` ganancias) |
| Parque | Activar Centro Robótico + Camión | `$2200` | `AGV-04/05` + camión pesado (`+50%` ganancias) |

*(Multiplicador máximo con todo desbloqueado: `x2.65`, 5 AGVs activos, 2 camiones con bonus de lote de `$180`/`$250` antes de multiplicador. Todo vive en `.tres` dentro de `data/`.)*

---

## 5. Espacio para Sumar Más (Ideas Futuras)

- [ ] **Escáner de mano:** escanear etiquetas manualmente antes del arco automático.
- [ ] **Paquetes refrigerados y SLA estricto** con contador regresivo en Express.
- [ ] **Autoelevador / transpaleta conducible** para pallets múltiples.
- [ ] **Cintas elevadas entre galpones** para conectar físicamente G1 ↔ Sector B ↔ Parque.
- [ ] **Eventos de demanda:** *Hot Sale / Cyber Monday / Fiestas* con multiplicadores temporales.
- [ ] **Operarios NPC** contratables y segundo parque industrial (prestigio).
- [ ] **Audio ambiente industrial** (zumbido fluorescente inicial → silencio limpio).
