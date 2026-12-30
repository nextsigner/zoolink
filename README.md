# zoolink

El cielo de este momento en Buenos Aires, en un **rectángulo zodiacal**: en lugar de la rueda clásica, el mapa
ocupa el alto de la pantalla vertical del celular. Se actualiza solo cada 4 minutos (lo que tarda el
Ascendente en avanzar cerca de un grado), y en cada revisión avisa con la voz qué aspectos forman los
tránsitos con las cartas natales del perfil del usuario.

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

## Perfiles

Al iniciar carga `perfil_<nombre de usuario de Runik>.json`. Lo busca primero en `Documents/Zoolink` del celular
y después en la carpeta [`perfiles`](perfiles) de este repositorio. Las cartas tienen la misma estructura que
los archivos de zoolv6:

```json
{
  "usuario": "RicardoMartin",
  "cartas": [
    { "params": { "t": "vn", "n": "Ricardo", "d": 20, "m": 6, "a": 1975, "h": 23, "min": 0, "gmt": -3,
                  "lat": -35.475, "lon": -69.58333, "alt": 1402, "c": "Malargüe, Mendoza, Argentina", "hsys": "T" },
      "exts": [] }
  ]
}
```

Para agregar una carta se copia el contenido de su archivo de zoolv6 dentro de `cartas`. **Este repositorio es
público**: las cartas que no se quieran publicar van en `Documents/Zoolink` del celular.

## Informes

Se informan conjunciones, oposiciones, trígonos y cuadraturas de los 20 cuerpos en tránsito con los 20 natales,
del más exacto al menos exacto. Si no hay ninguno, la voz no dice nada (salvo en vigilia).

## Configuración

El botón de arriba a la derecha abre la configuración:

- **Mapas que se informan**: cada carta del perfil se activa o desactiva.
- **Vigilia**: la voz repite sin parar las posiciones de todos los cuerpos, haya o no algo que informar.
- **Informe por Pushover**: manda los aspectos cuando aparece uno nuevo, no en cada revisión. Llega siempre al
  celular de Ricardo Martín.
- **Usar el lugar de la carta**: el mapa se calcula en las coordenadas de la carta que se está revisando, en vez
  de Buenos Aires. Con varias cartas, cambia al pasar de una a otra.
- **Revisar cada**: de 1 minuto a 2 horas.
- **Orbe**: de 15' a 5°. Al empezar es 1°.

## Otros detalles

La pantalla queda fija en vertical y no se apaga mientras la app está abierta.

## Archivos

| Archivo | Contenido |
|---|---|
| `main.qml` | Ventana, cálculo y reloj |
| `Configuracion.qml` | Pantalla de configuración |
| `Perfil.qml`, `perfiles/` | Lectura del perfil, y los perfiles |
| `Voz.qml`, `Pushover.qml` | Los dos modos de informar |
| `js/Informe.js` | Búsqueda de aspectos y textos. Se prueba con `node pruebas/informe.js` |
| `js/Rectangulo.js` | El dibujo del rectángulo zodiacal |
| `js/Astro.js`, `js/Glifos.js`, `js/Fechas.js` | Copias de zoolv6 |
| `CargadorSwe.qml` | Copia de runik-swe-plugin |
