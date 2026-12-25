# Game Design Document (GDD) — Proyecto Cajas

## 1. Visión y Fantasía

**Proyecto Cajas** es un juego **incremental 3D en primera persona** (Godot 4.8) sobre rescatar una empresa logística en quiebra.

El jugador arranca dentro de un **galpón chico y hecho un desastre**, lleno de cartones rotos, ítems sueltos y envíos atrasados. No hay magia ni menús planos que resuelvan todo desde el inicio: **limpiás y cargás cada cosa con tus propias manos**. Con el dinero que ganás, remodelás el depósito (de desordenado a limpio e iluminado), comprás herramientas de carga, instalás automatización física y finalmente **abrís portones metálicos enrollables** que conectan con naves más grandes hasta conformar un **parque industrial automatizado**.

---

## 2. Loop de Juego Principal

1. **Etapa de Rescate (Quiebra):**
   - Tirar basura y cartones rotos al contenedor verde (`TrashBin`).
   - Embalar ítems sueltos dentro de cajas de envío abiertas (`OpenShippingBox`) y sellarlas.
   - Levantar y despachar todos los paquetes atrasados (`is_backlog_order = true`) en la `Zona de Despacho`.
2. **Etapa Operativa (Galpón 1):**
   - Al completar el backlog de quiebra, el `OrderSpawner` activa la llegada constante de pedidos.
   - Comprás mejoras físicas en el piso (`BuildPad`):
     - **Remodelación (Piso + LEDs):** cambia el concreto sucio por epoxi limpio, mejora la iluminación y aumenta el valor de cada envío (`+25%`).
     - **Zorra / Carro de mano:** reduce el esfuerzo de levantar cajas pesadas y mejora la velocidad al cargarlas.
3. **Expansión (Portones Enrollables):**
   - Al cumplir los requisitos de una zona y pagar la expansión en el tablero lateral, el **`ShutterGate` (Sector B)** se levanta con animación y desbloquea la siguiente nave.
4. **Automatización y Parque Industrial (Fases futuras):**
   - Cintas transportadoras, escáneres automáticos, desviadores por zona, robots autónomos (AGV), múltiples muelles de camiones y un patio exterior conectando depósitos especializados.

---

## 3. Reglas Físicas y Táctiles de Carga

La fisicalidad del arranque es clave para que cada mejora posterior se sienta gratificante:

- **Capacidad inicial de 1 solo objeto en mano:** No se puede levantar nada más hasta soltar el ítem actual, tirarlo al contenedor o guardarlo dentro de una caja abierta.
- **Categorías de objetos (`CarryableData`):**
  - `TRASH` (Basura): liviana, va al contenedor verde y paga un pequeño monto por reciclaje/orden.
  - `LOOSE_PRODUCT` (Producto suelto): entra en cajas de envío abiertas (`OpenShippingBox`).
  - `SEALED_PACKAGE` (Paquete sellado): listo para llevar a `ShippingDock`.
  - `CONTAINER_BOX` (Reservado para cajas contenedoras portátiles).
- **Esfuerzo y peso (`SizeTier`):**
  - `SMALL` (ej. 1.2–3 kg): agarre instantáneo, movilidad casi intacta.
  - `MEDIUM` (ej. 9 kg): breve tiempo de levantamiento (`0.25 s`), ligera reducción de velocidad (`0.84x`).
  - `HEAVY` (ej. 24 kg): requiere mantener `E` (`0.85 s`) para levantarla, caminata mucho más lenta (`0.52x`), **sin sprint ni salto**.
  - `BULKY` (reservado para pallets y electrodomésticos grandes).

---

## 4. Economía y Progresión Inicial (Galpón 1)

| Elemento | Valor / Efecto |
| :--- | :--- |
| Basura de cartón (`×6`) | `$5` c/u (`$30` total) |
| Ítems sueltos (`×3`) | Empacados en `OpenShippingBox` → paquete de `$25`–`$40` |
| Paquete chico backlog (`×2`) | `$25` c/u (`$50`) |
| Paquete mediano backlog (`×1`) | `$40` |
| Caja pesada backlog (`×1`) | `$75` |
| Mejora: Remodelar Piso y Luces | `$120` → `+25%` ganancia en envíos |
| Mejora: Zorra / Asistente de Carga | `$180` → `+0.35` vel. con peso y `0.4x` tiempo de levante |
| Expansión: Portón `SECTOR B` | `$300` + backlog Galpón 1 limpio |

*(Los valores viven en archivos `.tres` dentro de `data/` para balancear sin tocar scripts.)*

---

## 5. Espacio para Sumar Más (Ideas / Backlog Flexible)

Esta sección queda abierta para las mecánicas adicionales que vayamos sumando:

- [ ] **Escáner de mano:** escanear etiquetas con código de barras (beep + destino/zona).
- [ ] **Tipos especiales de paquetes:** Express (con timer/SLA), Frágiles (daño si se tiran fuerte), Refrigerados, Pallets pesados.
- [ ] **Vehículos y herramientas físicas:** Zorra real que se empuja, transpaleta manual, autoelevador.
- [ ] **Automatización completa:** Cintas rectas/curvas, escáner de arco, clasificadores por color/etiqueta, robots móviles (AGV) y brazos robóticos.
- [ ] **Eventos de demanda:** Picos tipo *Hot Sale / Cyber Monday / Fiestas* con multiplicadores.
- [ ] **Operarios contratables:** NPCs que limpian, cargan o atienden muelles.
- [ ] **Flota de camiones / Vans reales** entrando y saliendo de los muelles.
- [ ] **Sistema de prestigio o expansión regional** (abrir un segundo parque industrial).
- [ ] **Pasarela elevada / Torre de control** para contemplar toda la operación andando sola.
- [ ] **Audio inmersivo:** zumbido de luces viejas → silencio limpio, golpes de cartón según peso, beep de escáner, motor del portón.
