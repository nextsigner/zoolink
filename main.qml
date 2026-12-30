import QtQuick
import "js/Astro.js" as A
import "js/Glifos.js" as G
import "js/Rectangulo.js" as R

// Zoolink para Runik (Qt 6): el mapa del cielo de este momento en Buenos Aires, en un
// rectángulo zodiacal pensado para la pantalla vertical. Se actualiza cada 4 minutos.
// Los cálculos los hace Swiss Ephemeris (runik-swe-plugin).
Window {
    id: app
    visible: true
    width: 411
    height: 890
    visibility: Qt.platform.os === 'android' ? Window.FullScreen : Window.Windowed
    title: "Zoolink"
    color: 'black'

    // Lugar del mapa. Argentina usa GMT -3 todo el año
    readonly property string lugar: "Buenos Aires, Argentina"
    readonly property real lat: -34.6037
    readonly property real lon: -58.3816
    readonly property int alt: 25
    readonly property int gmt: -3
    readonly property string hsys: 'T'        // casas topocéntricas, como en zoolv6
    readonly property int cada: 4 * 60000

    property var carta: null
    property real momento: 0                  // el del mapa que se ve (ms)
    property int sel: -1                      // cuerpo tocado
    property bool falla: false
    property string estado: "Cargando…"

    Component.onCompleted: {
        try { dispositivo.orientacion("vertical") } catch (e) { console.log("Zoolink: esta APK no fija la orientación") }
        try { dispositivo.pantallaEncendida = true } catch (e) { }
        Qt.callLater(cargar)
    }
    Component.onDestruction: {
        try { dispositivo.orientacion("libre"); dispositivo.pantallaEncendida = false } catch (e) { }
    }

    // --- Cálculo ---
    CargadorSwe {
        id: cargador
        onTextoChanged: if (texto !== "") app.estado = texto
        onListo: app.calcular()
        onFallo: function (error) {
            app.falla = true
            app.estado = "No se pudo cargar el plugin de Swiss Ephemeris.\n\n" + error + "\n\nRevisá la conexión a internet y tocá la pantalla para probar de nuevo."
        }
    }
    function cargar() { falla = false; estado = "Cargando…"; cargador.cargar() }
    function calcular() {
        try {
            let swe = cargador.swe, ms = Date.now(), f = new Date(ms)
            let a = f.getUTCFullYear(), m = f.getUTCMonth() + 1, d = f.getUTCDate(), h = f.getUTCHours(), min = f.getUTCMinutes()
            let j = JSON.parse(swe.getHousesPos(a, m, d, h, min, 0, lat, lon, alt, hsys))
            if (!j.ph) throw "no se pudieron calcular las casas"
            let c = { cusp: [], asc: j.asc, mc: j.mc, c: [] }
            for (let i = 1; i <= 12; i++) c.cusp.push(j.ph['h' + i].gdec)
            for (let k = 0; k < 20; k++) {
                let b = JSON.parse(swe.getBodiePosJson(A.cuerposSwe[k], a, m, d, h, min, 0, lon, lat, alt))
                if (b.gdec === undefined) { c.c.push({ g: 0, r: false, h: 1, falla: true }); continue }
                let g = k === 10 ? A.norm360(b.gdec + 180) : b.gdec     // 10 es el Nodo Sur
                c.c.push({ g: g, r: b.isRetro === true, h: A.casaDe(g, c.cusp) })
            }
            momento = ms
            carta = c
            estado = ""
        } catch (e) {
            falla = true
            carta = null
            estado = "No se pudo calcular el mapa: " + e + "\n\nTocá la pantalla para probar de nuevo."
        }
        lienzo.requestPaint()
    }
    // Se mira el reloj seguido, y no un solo Timer de 4 minutos, para que al volver
    // a la app después de un rato el mapa se ponga al día enseguida
    Timer {
        interval: 2000; repeat: true; running: app.carta !== null
        onTriggered: { let d = Date.now() - app.momento; if (d >= app.cada || d < 0) app.calcular() }
    }

    function hora(ms) { let f = new Date(ms + gmt * 3600000); return A.dd(f.getUTCHours()) + ":" + A.dd(f.getUTCMinutes()) }
    function fecha(ms) { let f = new Date(ms + gmt * 3600000); return f.getUTCDate() + "/" + (f.getUTCMonth() + 1) + "/" + f.getUTCFullYear() }
    function detalle(i) {
        let b = carta.c[i]
        return A.cuerpos[i] + ": " + A.posTexto(b.g) + "\nCasa " + b.h + (b.r ? ", retrógrado" : "")
    }

    // --- Pantalla: siempre vertical, aunque la ventana quede apaisada ---
    Item {
        id: hoja
        anchors.centerIn: parent
        height: parent.height
        width: Math.min(parent.width, parent.height * 0.75)
        readonly property real libre: height * 0.1 - width * 0.092    // alto que queda para los textos

        Canvas {
            id: lienzo
            anchors.fill: parent
            property var pos: []
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                let ctx = getContext('2d')
                ctx.reset()
                if (!app.carta || width < 50) return
                pos = R.dibujar(ctx, { w: width, h: height, carta: app.carta, sel: app.sel, A: A, G: G })
            }
        }
        Image {
            anchors.centerIn: parent
            width: hoja.width > 0 ? R.medidas(hoja.width, hoja.height).mundo : 0
            height: width
            visible: app.carta !== null
            source: "imgs/mundo.png"
            smooth: true
            mipmap: true
        }
        // Arriba, el momento del mapa. Abajo, el lugar o el cuerpo que se tocó.
        // El texto queda por fuera de los números de las casas
        Rotulo {
            anchors.bottom: parent.top
            anchors.bottomMargin: -hoja.libre
            text: app.carta ? app.fecha(app.momento) + "  " + app.hora(app.momento) : ""
        }
        Rotulo {
            anchors.top: parent.bottom
            anchors.topMargin: -hoja.libre
            color: app.sel >= 0 ? '#FBE103' : 'white'
            text: !app.carta ? "" : app.sel >= 0 ? app.detalle(app.sel) : app.lugar + "\nPróximo mapa: " + app.hora(app.momento + app.cada)
        }
        MouseArea {
            anchors.fill: parent
            onClicked: function (mouse) {
                if (app.falla) { app.cargar(); return }
                if (!app.carta) return
                let m = -1, d = 1e9
                for (let i = 0; i < lienzo.pos.length; i++) {
                    let p = lienzo.pos[i], q = Math.sqrt((p.x - mouse.x) * (p.x - mouse.x) + (p.y - mouse.y) * (p.y - mouse.y))
                    if (q < p.r && q < d) { d = q; m = p.i }
                }
                app.sel = m === app.sel ? -1 : m
                lienzo.requestPaint()
            }
        }
    }
    component Rotulo: Text {
        width: hoja.width * 0.96
        anchors.horizontalCenter: parent.horizontalCenter
        horizontalAlignment: Text.AlignHCenter
        color: 'white'
        font.pixelSize: Math.max(9, Math.min(hoja.width * 0.05, hoja.libre * 0.4))
        font.bold: true
        wrapMode: Text.Wrap
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    Text {
        anchors.centerIn: parent
        width: parent.width * 0.9
        visible: text !== ""
        text: app.estado
        color: 'white'
        font.pixelSize: Math.min(app.width, app.height) * 0.06
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
}
