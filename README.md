# zoolink

El cielo de este momento en Buenos Aires, en un **rectángulo zodiacal**: en lugar de la rueda clásica, el mapa
ocupa el alto de la pantalla vertical del celular. Se actualiza solo cada 4 minutos (lo que tarda el
Ascendente en avanzar cerca de un grado).

Es una app para [Runik](https://github.com/nextsigner/runik).

## Probarla

1. Instalar Runik desde [Releases](https://github.com/nextsigner/runik/releases/latest).
2. Escribir `https://github.com/nextsigner/zoolink` y tocar **Actualizar**.

La primera vez descarga sola [runik-swe-plugin](https://github.com/nextsigner/runik-swe-plugin), que hace los
cálculos con Swiss Ephemeris.

## Cómo se lee

- El **borde rojo** encierra el mapa. El Ascendente está en la mitad del lado izquierdo y los signos
  giran al revés de las agujas del reloj, igual que en la rueda.
- La **franja de colores** son los 12 signos: fuego rojo, tierra amarillo, aire celeste, agua azul. Cada grado
  ocupa el mismo largo del borde, así que todos los signos miden igual y los opuestos quedan enfrentados.
- Las **líneas** que salen del mundo son las cúspides de las casas (sistema topocéntrico). El número, donde la
  línea corta el borde, es la casa que empieza ahí. Las blancas llenas son los ángulos: 1, 4, 7 y 10.
- Los **glifos** son los 20 cuerpos de [zoolv6](https://github.com/nextsigner/zoolv6), con su grado. En rojo,
  retrógrado. Si hay varios juntos se separan, y una línea fina marca el grado exacto de cada uno.
- Al **tocar un cuerpo**, abajo aparece su posición completa y su casa.

La pantalla queda fija en vertical y no se apaga mientras la app está abierta.

## Archivos

| Archivo | Contenido |
|---|---|
| `main.qml` | Ventana, cálculo y reloj. Arriba de todo están el lugar, las casas y cada cuánto se actualiza |
| `js/Rectangulo.js` | El dibujo del rectángulo zodiacal |
| `js/Astro.js`, `js/Glifos.js` | Copias de zoolv6 |
| `CargadorSwe.qml` | Copia de runik-swe-plugin |
