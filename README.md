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

- **Adentro** del rectángulo están los cuerpos de una carta natal del perfil, y **afuera** los que están en
  tránsito en este momento. Son los 20 de [zoolv6](https://github.com/nextsigner/zoolv6), con su grado (en rojo,
  retrógrado). Si hay varios juntos se separan, y una línea fina marca el grado exacto de cada uno.
- Con varias cartas activas, adentro se ve la carta de la que habla la voz, y en cada revisión se pasa a otra.
- La **franja de colores** son los 12 signos: fuego rojo, tierra amarillo, aire celeste, agua azul. Cada grado
  ocupa el mismo largo del borde, así que todos los signos miden igual y los opuestos quedan enfrentados.
- **Casas natales**: las líneas de adentro, con su número cerca del mundo. El Ascendente natal está en la mitad del
  lado izquierdo y los signos giran al revés de las agujas del reloj, igual que en zoolv6.
- **Casas del momento**: las líneas de afuera, que terminan en un número. Se calculan en el lugar actual de la persona.
- Cada número es el de la casa que empieza en esa línea. Los blancos llenos son los ángulos: 1, 4, 7 y 10.
- Cuando la voz dice un **aspecto**, se traza en el mapa: una línea une el grado del cuerpo en tránsito con el del natal,
  y los dos glifos quedan en amarillo. Conjunción azul, oposición roja, trígono verde y cuadratura naranja, como en zoolv6.
- Al **tocar un cuerpo**, abajo aparece su posición completa y su casa.
- Al **tocar el mundo**, los relatos se ponen en pausa (el mundo se ve a media luz) o siguen. Al seguir se repite la
  frase que se cortó. En pausa el mapa se sigue actualizando y Pushover sigue avisando.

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

Cada carta puede llevar además el lugar donde está la persona **ahora**, al lado de `params`. Sirve para las casas
del momento, las de afuera. Si no está, se usa Buenos Aires:

```json
"actual": { "c": "Madrid, España", "lat": 40.4168, "lon": -3.7038, "alt": 650 }
```

Para agregar una carta se copia el contenido de su archivo de zoolv6 dentro de `cartas`. **Este repositorio es
público**: las cartas que no se quieran publicar van en `Documents/Zoolink` del celular.

## Informes

Se informan conjunciones, oposiciones, trígonos y cuadraturas de los 20 cuerpos en tránsito con los 20 natales,
del más exacto al menos exacto, y por qué casa natal pasa cada cuerpo en tránsito. Si no hay ninguno, la voz no dice nada (salvo en vigilia).

## Configuración

El botón de arriba a la derecha abre la configuración:

- **Mapas que se informan**: cada carta del perfil se activa o desactiva.
- **Vigilia**: la voz repite sin parar las posiciones de todos los cuerpos, haya o no algo que informar.
- **Informe por Pushover**: manda los aspectos cuando aparece uno nuevo, no en cada revisión. Llega siempre al
  celular de Ricardo Martín.
- **Mapa del momento en el lugar de nacimiento**: para las casas de afuera. Si está en NO, se usa el lugar actual.
- **Espera entre la descripción de un cuerpo y otro**: de 0 a 30 segundos. Al empezar son 2. Vale también para los videos.
- **Revisar cada**: de 1 minuto a 2 horas.
- **Orbe**: de 15' a 5°. Al empezar es 1°.

## Grabar un video

**Ctrl + G**, con el celular en vertical, abre un cuadro para elegir:

- **El momento de los tránsitos**: el actual, o una fecha y una hora de Argentina (se tiene en cuenta el horario de
  verano de cada época). Años 1200 a 2399.
- **Los mapas del perfil** que se repasan. Aparecen marcados los que están activados en la configuración.

Con **GRABAR** (o Enter) graba un video en `Descargas/Zoolink <cartas> <fecha y hora>.mp4`:

1. Android pide permiso para grabar la pantalla. Si deja elegir, hay que compartir la pantalla completa.
2. "Ricardo Martín Pizarro presenta", y una placa con la fecha y las cartas que se van a ver.
3. Cada carta con todos sus aspectos. Cada aspecto se traza en el mapa mientras se lo nombra, y entre uno y otro se
   espera lo que diga la configuración.
4. El cierre, de 20 segundos: "Creado por el Astrólogo Ricardo Martín Pizarro" y cómo pedir un video. El texto está en
   `CIERRE`, `CIERRE_VOZ` y `CIERRE_MS`, en `js/Guion.js`.

La voz también dice todas las placas. Con **Ctrl + G**, **Escape** o Atrás se cancela sin guardar. La primera vez
descarga [runik-stream-plugin](https://github.com/nextsigner/runik-stream-plugin), y si el que hay en el equipo es anterior al
que hace falta (`versionMinima`, en `Grabador.qml`) lo actualiza solo. Si Runik ya tenía cargado el anterior, ofrece reiniciar.
Los avisos se muestran en letra grande, los dice la voz y quedan hasta que se cierran. Conviene activar *No molestar*.

El video lleva un marco blanco de 2 px en el borde. El mapa ocupa el 90 % de la pantalla y, mientras se graba, todo
(también las placas) se achica un 15 % más, para que los botones y títulos de TikTok y YouTube no lo tapen. Se cambia en
`achique`, en `Grabador.qml`.

## Teclas

| Tecla | Qué hace |
|---|---|
| **Ctrl + G** | Graba un video. |
| **Ctrl + S** | Cambia por dónde sale la voz: automático, cada salida conectada (parlante, Bluetooth, auriculares, USB, HDMI) y, al final, el selector de Android, que es donde suelen aparecer las TV inalámbricas. Dice "Sonido" y el nombre por la salida nueva, y la recuerda. Usa [runik-acm-plugin](https://github.com/nextsigner/runik-acm-plugin), que se descarga la primera vez. El sonido del video grabado no cambia. |
| **F5** | Pregunta si se quiere actualizar la aplicación. Con las flechas o Tab se elige **Sí** o **No**, y Enter confirma. Con Sí, Runik descarga la última versión y vuelve a abrir Zoolink. No funciona mientras se graba. |
| **Ctrl + P** | En un escritorio (la TV con Smart Connect, por ejemplo), pone una ventana vertical de 9:16, de todo el alto, a la izquierda. |

Android no deja que una ventana se cambie el tamaño, así que **Ctrl + P** abre otra en ese lugar y cierra la anterior.
Necesita Runik v1.12.30.1. Con una versión anterior, o si el equipo no tiene ventanas libres, Zoolink usa solo la parte
izquierda de la ventana, y con **Ctrl + P** vuelve a ocuparla toda.

En un escritorio, **Ctrl + G** graba solo la app, en 1920 de alto, sin pedir permiso para capturar la pantalla. Necesita
runik-stream-plugin 1.2.0.

## Otros detalles

En el celular la pantalla queda fija en vertical. No se apaga mientras la app está abierta.

## Archivos

| Archivo | Contenido |
|---|---|
| `main.qml` | Ventana, cálculo y reloj |
| `Configuracion.qml` | Pantalla de configuración |
| `Boton.qml`, `Opcion.qml` | Controles |
| `Sonido.qml` | Elección de la salida del sonido |
| `js/HusoArgentina.js` | Hora de Argentina en cada época |
| `Perfil.qml`, `perfiles/` | Lectura del perfil, y los perfiles |
| `Voz.qml`, `Pushover.qml` | Los dos modos de informar |
| `Actualizacion.qml` | El cuadro de F5, copiado de judo |
| `Aviso.qml` | Los avisos que hay que leer |
| `DialogoVideo.qml`, `Grabador.qml`, `js/Guion.js` | El video. Se prueban con `node pruebas/guion.js` y `node pruebas/grabador.js` |
| `js/Informe.js` | Búsqueda de aspectos y textos. Se prueba con `node pruebas/informe.js` |
| `js/Rectangulo.js` | El dibujo del rectángulo zodiacal |
| `js/Astro.js`, `js/Glifos.js`, `js/Fechas.js` | Copias de zoolv6 |
| `CargadorSwe.qml` | Copia de runik-swe-plugin |
