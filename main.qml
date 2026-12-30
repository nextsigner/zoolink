import QtQuick
import QtCore
import "js/Astro.js" as A
import "js/Glifos.js" as G
import "js/Rectangulo.js" as R
import "js/Fechas.js" as F
import "js/Informe.js" as I

// Zoolink para Runik (Qt 6): el mapa del cielo de este momento en Buenos Aires, en un
// rectángulo zodiacal pensado para la pantalla vertical. En cada revisión (cada 4 minutos, o lo
// que diga la configuración) lo actualiza y busca aspectos con las cartas del perfil del usuario
// (Perfil.qml), que informa con la voz y, si se activa, por Pushover.
// Los cálculos los hace Swiss Ephemeris (runik-swe-plugin).
Window {
    id: app
    visible: true
    width: 411
    height: 890
    visibility: Qt.platform.os === 'android' ? Window.FullScreen : Window.Windowed
    title: "Zoolink"
    color: 'black'

    // Lugar del mapa si no se usa el de la carta. La hora que se muestra es siempre la de Argentina
    readonly property var casaCentral: ({ c: "Buenos Aires, Argentina", lat: -34.6037, lon: -58.3816, alt: 25 })
    readonly property int gmt: -3
    readonly property string hsys: 'T'        // casas topocéntricas, como en zoolv6
    readonly property int cada: Math.max(1, ajustes.minutos) * 60000

    property var carta: null
    property string lugar: casaCentral.c      // el del mapa que se ve
    property int centro: -1                   // carta cuyo lugar usa el mapa, o -1
    property var natales: []                  // las cartas del perfil, ya calculadas
    property bool pendiente: false            // hubo una revisión mientras la voz decía la anterior
    property int hablado: -1                  // cuerpo del que está hablando la voz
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

    Settings {
        id: ajustes
        category: "zoolink"
        property string apagadas: ""          // cartas que no se informan: [clave][clave]
        property bool vigilia: false
        property bool pushover: false
        property bool lugarDeCarta: false
        property int minutos: 4
        property int orbeMin: 60              // orbe, en minutos de arco
        property string avisados: ""          // aspectos ya mandados por Pushover, por carta (JSON)
    }
    Perfil { id: miPerfil }
    Pushover { id: avisador }

    // Volver de Android: primero cierra la configuración
    onClosing: function (close) { if (config.visible) { close.accepted = false; config.cerrar() } }

    // --- Cálculo ---
    CargadorSwe {
        id: cargador
        onTextoChanged: if (texto !== "") app.estado = texto
        onListo: app.iniciar()
        onFallo: function (error) {
            app.falla = true
            app.estado = "No se pudo cargar el plugin de Swiss Ephemeris.\n\n" + error + "\n\nRevisá la conexión a internet y tocá la pantalla para probar de nuevo."
        }
    }
    function cargar() { falla = false; estado = "Cargando…"; cargador.cargar() }

    // Carta de un momento UT (ms) en un lugar {lat, lon, alt}
    function hacerCarta(ms, l, sistema) {
        let swe = cargador.swe, u = F.deUtc(ms), alto = Math.round(l.alt)
        let j = JSON.parse(swe.getHousesPos(u.a, u.m, u.d, u.h, u.min, 0, l.lat, l.lon, alto, sistema))
        // Cerca de los polos algunos sistemas no existen: se usa Porphyrius, como en zoolv6
        if (!j.ph) j = JSON.parse(swe.getHousesPos(u.a, u.m, u.d, u.h, u.min, 0, l.lat, l.lon, alto, 'O'))
        if (!j.ph) throw "no se pudieron calcular las casas"
        let c = { cusp: [], asc: j.asc, mc: j.mc, c: [] }
        for (let i = 1; i <= 12; i++) c.cusp.push(j.ph['h' + i].gdec)
        for (let k = 0; k < 20; k++) {
            let b = JSON.parse(swe.getBodiePosJson(A.cuerposSwe[k], u.a, u.m, u.d, u.h, u.min, 0, l.lon, l.lat, alto))
            if (b.gdec === undefined) { c.c.push({ g: 0, r: false, h: 1, falla: true }); continue }
            let g = k === 10 ? A.norm360(b.gdec + 180) : b.gdec     // 10 es el Nodo Sur
            c.c.push({ g: g, r: b.isRetro === true, h: A.casaDe(g, c.cusp) })
        }
        return c
    }
    function iniciar() {
        try {
            miPerfil.cargar()
            let L = []
            for (let i = 0; i < miPerfil.cartas.length; i++) {
                let p = miPerfil.cartas[i].params
                L.push(hacerCarta(F.msUT(p), p, p.hsys || hsys))
            }
            natales = L
        } catch (e) { natales = []; miPerfil.problema = "No se pudo calcular el perfil: " + e; console.log("Zoolink, perfil: " + e) }
        revisar()
    }
    function activas() {
        let L = []
        for (let i = 0; i < natales.length; i++) if (ajustes.apagadas.indexOf("[" + miPerfil.clave(i) + "]") < 0) L.push(i)
        return L
    }
    function lugarPara(i) { return ajustes.lugarDeCarta && i >= 0 ? miPerfil.cartas[i].params : casaCentral }
    // Pone en el mapa el momento actual, en el lugar de la carta i (o en Buenos Aires)
    function ponerMapa(i) {
        let l = lugarPara(i)
        carta = hacerCarta(momento, l, hsys)
        lugar = l.c
        centro = i
        lienzo.requestPaint()
    }
    // Actualiza el mapa, busca aspectos con las cartas activas y los informa
    function revisar() {
        try {
            momento = Date.now()
            let L = activas()
            ponerMapa(L.length ? L[0] : -1)
            estado = ""
        } catch (e) {
            falla = true
            carta = null
            estado = "No se pudo calcular el mapa: " + e + "\n\nTocá la pantalla para probar de nuevo."
            lienzo.requestPaint()
            return
        }
        if (ajustes.pushover) avisar()
        // En vigilia el relato da vueltas solo, y cada vuelta toma lo último que se calculó
        if (voz.hablando || tVuelta.running) pendiente = true; else informar()
    }
    function aspectosDe(i) {
        let l = lugarPara(i)
        return I.buscar(A, l === lugarPara(centro) ? carta : hacerCarta(momento, l, hsys), natales[i], ajustes.orbeMin / 60)
    }
    function informar() {
        pendiente = false
        if (!carta) return
        let R = activas().map(function (i) { return { c: i, nombre: miPerfil.cartas[i].params.n, aspectos: app.aspectosDe(i) } })
        voz.decir(I.relato(A, R, ajustes.vigilia ? carta : null))
    }
    Voz {
        id: voz
        onEmpieza: function (item) {
            app.hablado = item.i
            // El mapa pasa al lugar de la carta de la que se habla
            if (ajustes.lugarDeCarta && item.c >= 0 && item.c !== app.centro) app.ponerMapa(item.c)
            lienzo.requestPaint()
        }
        onTermino: {
            app.hablado = -1
            lienzo.requestPaint()
            if (ajustes.vigilia || app.pendiente) tVuelta.restart()
        }
    }
    Timer { id: tVuelta; interval: 3000; onTriggered: app.informar() }

    // Pushover: solo cuando aparece algún aspecto que no estaba en el aviso anterior
    function avisar() {
        let antes = {}
        try { antes = JSON.parse(ajustes.avisados || "{}") } catch (e) { }
        let envios = []
        for (const i of activas()) {
            let L = aspectosDe(i), k = miPerfil.clave(i), viejos = antes[k] || [], m = I.mensaje(A, L, viejos)
            antes[k] = L.map(I.clave)
            if (m !== "") envios.push({ k: k, viejos: viejos, titulo: "Zoolink: carta de " + miPerfil.cartas[i].params.n, m: hora(momento) + "  " + m })
        }
        ajustes.avisados = JSON.stringify(antes)
        for (const e of envios) avisador.enviar(e.titulo, e.m, function (ok) {
            if (ok) return
            // No salió: se olvida, así se intenta de nuevo en la próxima revisión
            let a = {}
            try { a = JSON.parse(ajustes.avisados || "{}") } catch (x) { }
            a[e.k] = e.viejos
            ajustes.avisados = JSON.stringify(a)
        })
    }
    // Al cerrar la configuración se empieza de nuevo con lo que se haya elegido
    function aplicar() {
        tVuelta.stop()
        voz.callar()
        hablado = -1
        if (carta) revisar()
    }

    // Se mira el reloj seguido, y no un solo Timer largo, para que al volver
    // a la app después de un rato el mapa se ponga al día enseguida
    Timer {
        interval: 2000; repeat: true; running: app.carta !== null && !config.visible
        onTriggered: { let d = Date.now() - app.momento; if (d >= app.cada || d < 0) app.revisar() }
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
                pos = R.dibujar(ctx, { w: width, h: height, carta: app.carta, sel: app.sel >= 0 ? app.sel : app.hablado, A: A, G: G })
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
        // Arriba, el momento del mapa. Abajo, lo que dice la voz, el cuerpo que se tocó o el lugar.
        // El texto queda por fuera de los números de las casas
        Rotulo {
            y: 0
            width: hoja.width * 0.7
            text: app.carta ? app.fecha(app.momento) + "  " + app.hora(app.momento) : ""
        }
        Rotulo {
            y: hoja.height - height
            width: hoja.width * 0.96
            color: app.sel >= 0 || voz.actual ? '#FBE103' : 'white'
            text: !app.carta ? "" : app.sel >= 0 ? app.detalle(app.sel) : voz.actual ? voz.actual.t : app.lugar + "\nPróxima revisión: " + app.hora(app.momento + app.cada)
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
    // Botón de configuración, arriba a la derecha
    Rectangle {
        id: bConfig
        visible: app.carta !== null
        width: Math.max(28, Math.min(hoja.width * 0.1, hoja.libre * 0.85))
        height: width
        x: hoja.x + hoja.width * 0.97 - width
        y: Math.max(0, hoja.libre - height)
        radius: width * 0.15
        color: zConfig.pressed ? 'white' : 'black'
        border.color: 'white'
        border.width: 2
        Column {
            anchors.centerIn: parent
            spacing: bConfig.width * 0.13
            Repeater { model: 3; Rectangle { width: bConfig.width * 0.56; height: Math.max(2, bConfig.width * 0.08); color: zConfig.pressed ? 'black' : 'white' } }
        }
        MouseArea { id: zConfig; anchors.fill: parent; anchors.margins: -bConfig.width * 0.2; onClicked: config.abrir() }
        Accessible.role: Accessible.Button
        Accessible.name: "Configuración"
        Accessible.onPressAction: config.abrir()
    }
    component Rotulo: Text {
        height: hoja.libre
        anchors.horizontalCenter: parent.horizontalCenter
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: 'white'
        font.pixelSize: hoja.width * 0.05
        minimumPixelSize: 9
        fontSizeMode: Text.Fit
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
    Configuracion {
        id: config
        anchors.fill: parent
        perfil: miPerfil
        cfg: ajustes
        sinVoz: voz.falta
        onCerrada: app.aplicar()
    }
}
