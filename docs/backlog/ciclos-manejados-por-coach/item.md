---
name: ciclos-manejados-por-coach
magnitude: preliminary story
status: proposed
---

El ciclo y la semana del plan salen hoy solo de la fecha de inicio de la asignación (`UbicacionEnCiclo`): a las 4 semanas la app pasa al ciclo siguiente aunque falten días por entrenar. La coach tiene que decidir desde el plan cuándo termina un ciclo y empieza el siguiente, sin cambios automáticos por fecha. Cambia la decisión de `diseno.md` ("Ciclo", F7 "Asignaciones y calendario").

Origen (2026-11-29): "Noviembre 2026" pasó solo al ciclo 2 con un día pendiente del ciclo 1. Arreglo temporal en producción: las asignaciones activas de "Noviembre 2026" (`6afcad9a4dc2ae17433f958d`) y "Levantamiento Noviembre 2026" (`6b0414f17731ab72a95ae6cd`) tienen `fechaInicio` corrida del 01/11 al 09/11, así que **el lunes 2026-12-07 pasan al ciclo 2 automáticamente**.
