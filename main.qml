import QtQuick
import QtCore
import "js/Astro.js" as A
import "js/Glifos.js" as G
import "js/Rectangulo.js" as R
import "js/Fechas.js" as F
import "js/Informe.js" as I
import "js/Guion.js" as Guion
import "js/HusoArgentina.js" as Huso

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
    readonly property string hsys: 'T'        // casas topocéntricas, como en zoolv6
    readonly property int cada: Math.max(1, ajustes.minutos) * 60000

    property var carta: null
    property string lugar: casaCentral.c      // el del mapa que se ve
    property int centro: -1                   // carta que se ve adentro del rectángulo, o -1
    property var natales: []                  // las cartas del perfil, ya calculadas
    property bool pendiente: false            // hubo una revisión mientras la voz decía la anterior
    property int hablaT: -1                   // de qué habla la voz: cuerpo en tránsito
    property int hablaN: -1                   // y cuerpo natal
    property int hablaA: -1                   // aspecto entre los dos (Informe.js), que se traza en el mapa
    property real avance: 1                   // cuánto se ve de esa línea
    property bool pausado: false              // se toca el mundo: los relatos se detienen o siguen
    property int turno: 0
    property int turnoVigilia: 0
    property string aviso: ""                 // cómo salió el video
    property real momento: 0                  // el del mapa que se ve (ms)
    property int sel: -1                      // cuerpo tocado
    property bool selNatal: false             // y si es de los de adentro
    property bool falla: false
    property string estado: "Cargando…"

    Component.onCompleted: {
        if (!enEscritorio()) try { dispositivo.orientacion("vertical") } catch (e) { console.log("Zoolink: esta APK no fija la orientación") }
        try { dispositivo.pantallaEncendida = true } catch (e) { }
        sonido.salida = ajustes.salida
        sonido.restaurar()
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
        property int espera: 2                // segundos entre un cuerpo y otro
        property int orbeMin: 60              // orbe, en minutos de arco
        property string salida: ""            // por dónde sale la voz (Sonido.qml). Vacío: la que decida Android
        property string avisados: ""          // aspectos ya mandados por Pushover, por carta (JSON)
    }
    Perfil { id: miPerfil }
    Pushover { id: avisador }

    // Volver de Android: primero cierra la configuración
    onClosing: function (close) { if (actualizacion.abierto) { close.accepted = false; actualizacion.cerrar() } else if (grabador.activo) { close.accepted = false; grabador.cancelar() } else if (cartel.visible) { close.accepted = false; cartel.cerrar() } else if (dialogo.visible) { close.accepted = false; dialogo.cancelar() } else if (config.visible) { close.accepted = false; config.cerrar() } }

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
    function lugarPara(i) {
        if (i < 0) return casaCentral
        let k = miPerfil.cartas[i]
        return ajustes.lugarDeCarta ? k.params : k.actual || casaCentral
    }
    // Pone adentro la carta i, y calcula el cielo del momento en el lugar que corresponda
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
            // Con varias cartas, cada revisión muestra la siguiente. Si la voz está hablando de una, sigue esa
            ponerMapa(!L.length ? -1 : voz.hablando && L.indexOf(centro) >= 0 ? centro : L[turno++ % L.length])
            estado = ""
        } catch (e) {
            falla = true
            carta = null
            estado = "No se pudo calcular el mapa: " + e + "\n\nTocá la pantalla para probar de nuevo."
            lienzo.requestPaint()
            return
        }
        if (ajustes.pushover) avisarNuevos()
        // En vigilia el relato da vueltas solo, y cada vuelta toma lo último que se calculó
        if (voz.hablando || tVuelta.running) pendiente = true; else informar()
    }
    function aspectosDe(i) {
        let l = lugarPara(i)
        return I.buscar(A, l === lugarPara(centro) ? carta : hacerCarta(momento, l, hsys), natales[i], ajustes.orbeMin / 60)
    }
    function revisiones(cartas) { return cartas.map(function (i) { return { c: i, nombre: miPerfil.cartas[i].params.n, aspectos: app.aspectosDe(i) } }) }
    function informar() {
        pendiente = false
        if (!carta || grabador.activo) return
        // En vigilia, cada vuelta dice las posiciones en las casas natales de una de las cartas
        let L = activas(), v = L.length ? L[turnoVigilia++ % L.length] : -1
        voz.decir(I.relato(A, revisiones(L), ajustes.vigilia ? carta : null, v < 0 ? null : { c: v, nombre: miPerfil.cartas[v].params.n, cusp: natales[v].cusp }))
    }
    function resaltar(t, n, a) {
        hablaT = t; hablaN = n
        hablaA = a === undefined ? -1 : a
        avance = hablaA >= 0 ? 0 : 1
        if (hablaA >= 0) tTrazo.restart(); else tTrazo.stop()
        lienzo.requestPaint()
    }
    // La línea del aspecto se traza en poco más de medio segundo
    Timer { id: tTrazo; interval: 50; repeat: true; onTriggered: { app.avance = Math.min(1, app.avance + 0.08); if (app.avance >= 1) stop(); lienzo.requestPaint() } }
    // El mundo es el botón de play y pausa
    function playPausa() {
        if (pausado) {
            pausado = false
            voz.seguir()
            // Si mientras tanto hubo otra revisión, o no quedaba nada por decir, se empieza de nuevo
            if (pendiente || !voz.hablando) { tVuelta.stop(); informar() }
        } else {
            pausado = true
            voz.pausar()
            resaltar(-1, -1)
        }
    }
    Voz {
        id: voz
        espera: ajustes.espera
        acm: sonido.voz
        porAcm: sonido.salida !== ""
        onEmpieza: function (item) {
            // Adentro del rectángulo va la carta de la que se habla
            if (item.c >= 0 && item.c !== app.centro) app.ponerMapa(item.c)
            app.resaltar(item.i, item.k, item.a)
        }
        onTermino: {
            app.resaltar(-1, -1)
            if (ajustes.vigilia || app.pendiente) tVuelta.restart()
        }
    }

    // --- Salida del sonido (Ctrl+S) ---
    Sonido {
        id: sonido
        onSalidaChanged: ajustes.salida = salida
        onAviso: function (texto) { app.avisar(texto) }
        onCambio: function (texto) {
            app.avisarCorto(texto)
            if (!app.pausado) voz.intercalar(texto)      // se escucha por la salida nueva
        }
    }
    function cambiarSonido() { if (!grabador.activo) sonido.siguiente() }

    // --- Escritorio (Ctrl+P): ventana vertical, a la izquierda y de todo el alto ---
    property bool franja: false               // la app ocupa solo la parte izquierda de una ventana apaisada
    function pantalla() {
        try { let p = instancias.pantallaActual(); return p && p.h > 0 ? p : null } catch (e) { return null }       // Runik v1.12.30.1
    }
    function enEscritorio() {
        if (Qt.platform.os !== 'android') return true
        let p = pantalla()
        return p ? p.escritorio : false
    }
    function carpetaApp() { return decodeURIComponent(('' + Qt.resolvedUrl(".")).replace("file://", "")).replace(/\/+$/, "") }
    function ventanaVertical() {
        if (grabador.activo || dialogo.visible || cartel.visible) return
        if (franja) { franja = false; return }           // otra vez: vuelve a ocupar toda la ventana
        if (Qt.platform.os !== 'android') {
            visibility = Window.Windowed
            height = Screen.desktopAvailableHeight
            width = Math.round(height * 9 / 16)
            x = Screen.virtualX
            y = Screen.virtualY
            return
        }
        let p = pantalla(), apaisada = width > height
        if (!apaisada) { avisar(p && p.escritorio ? "La ventana ya está en vertical." : "Ctrl + P es para cuando Runik está en un escritorio, por ejemplo en la TV."); return }
        // Una ventana de Android no puede cambiarse el tamaño: se abre otra en su lugar y se cierra esta.
        // Si esta ya es la segunda, quiere decir que el equipo no respetó el tamaño: se usa solo la parte izquierda.
        if (p && p.escritorio && instancias.numero === 1) {
            tCambio.ranura = instancias.abrirEnArea("folder=" + carpetaApp(), p.id, p.x, p.y, Math.round(p.h * 9 / 16), p.h)
            if (tCambio.ranura > 0) {
                tVuelta.stop()
                voz.callar()
                avisarCorto("Abriendo la ventana vertical…")
                tCambio.vueltas = 0
                tCambio.start()
                return
            }
        }
        franja = true
    }
    Timer {
        id: tCambio
        property int ranura: 0
        property int vueltas: 0
        interval: 1000
        repeat: true
        onTriggered: {
            vueltas++
            if (vueltas >= 3 && instancias.estaAbierta(ranura)) { stop(); Qt.quit() }
            else if (vueltas >= 8) { stop(); app.franja = true; app.avisar("No se pudo abrir otra ventana: se usa la parte izquierda de esta."); app.aplicar() }
        }
    }
    Shortcut { sequence: "Ctrl+S"; autoRepeat: false; onActivated: app.cambiarSonido() }
    Shortcut { sequence: "Ctrl+P"; autoRepeat: false; onActivated: app.ventanaVertical() }

    // --- Video (Ctrl+G) ---
    function pedirVideo() {
        if (grabador.activo) { grabador.cancelar(); return }
        if (!carta || config.visible || dialogo.visible || cartel.visible) return
        aviso = ""
        if (marco.width > marco.height) { avisar(enEscritorio() ? "Apretá Ctrl + P para poner la ventana en vertical, y después Ctrl + G." : "Para grabar el video, poné el celular en vertical."); return }
        dialogo.abrir(activas(), local(Date.now()))
    }
    // cartas: índices de las que se repasan. f: {a, m, d, h, min} en hora de Argentina, o null para el momento actual
    function grabar(cartas, f) {
        try {
            tVuelta.stop()
            voz.callar()
            sel = -1
            resaltar(-1, -1)
            momento = f ? desdeLocal(f) : Date.now()
            ponerMapa(cartas[0])
            let l = local(momento), nombres = cartas.map(function (i) { return F.nombreArchivo(miPerfil.cartas[i].params.n) })
            // En un escritorio, o si la app no ocupa toda la ventana, se graba solo la app y no la pantalla
            let solo = franja || enEscritorio() || width > height
            grabador.ventana = solo ? app : null
            grabador.empezar(Guion.pasos(A, I, revisiones(cartas), l.d + " de " + F.meses[l.m - 1] + " de " + l.a, hora(momento), lugar, ajustes.espera),
                             "Zoolink " + nombres.slice(0, 4).join(" ") + " " + l.a + "-" + A.dd(l.m) + "-" + A.dd(l.d) + " " + A.dd(l.h) + "-" + A.dd(l.min))
        } catch (e) { avisar("No se pudo preparar el video: " + e); aplicar() }
    }
    // Lo que hay que leer: grande, con voz y hasta que se cierra
    function avisar(texto, accion) {
        cartel.abrir(texto, accion)
        voz.decirAviso(texto)
    }
    // Lo que no importa si se pierde: abajo, 12 segundos
    function avisarCorto(texto) {
        aviso = texto
        tAviso.restart()
        if (typeof accesibilidad !== "undefined") accesibilidad.anunciar(texto)
    }
    Timer { id: tAviso; interval: 12000; onTriggered: app.aviso = "" }
    Shortcut { sequence: "Ctrl+G"; autoRepeat: false; onActivated: app.pedirVideo() }
    Shortcut { sequence: "Esc"; enabled: grabador.activo; onActivated: grabador.cancelar() }
    Timer { id: tVuelta; interval: 3000; onTriggered: app.informar() }

    // Pushover: solo cuando aparece algún aspecto que no estaba en el aviso anterior
    function avisarNuevos() {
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
        resaltar(-1, -1)
        if (carta) revisar()
    }

    // Se mira el reloj seguido, y no un solo Timer largo, para que al volver
    // a la app después de un rato el mapa se ponga al día enseguida
    Timer {
        interval: 2000; repeat: true; running: app.carta !== null && !config.visible && !grabador.activo && !tCambio.running
        onTriggered: { let d = Date.now() - app.momento; if (d >= app.cada || d < 0) app.revisar() }
    }

    // Hora de Argentina de un momento, con el huso que regía en esa época
    function gmtEn(f) { if (!F.hayHusos()) F.cargarHusos(Huso.datos); return F.gmtHistorico(Huso.zona, f.a, f.m, f.d, f.h, f.min) }
    function local(ms) { return F.local(ms, gmtEn(F.local(ms, -3))) }
    function desdeLocal(f) { return F.utc(f.a, f.m, f.d, f.h, f.min) - gmtEn(f) * 3600000 }
    function hora(ms) { return F.horaTexto(local(ms)) }
    function fecha(ms) { return F.fechaCorta(local(ms)) }
    function detalle(i) {
        let b = (selNatal ? natales[centro] : carta).c[i], n = centro >= 0 ? miPerfil.cartas[centro].params.n : "", r = b.r ? ", retrógrado" : ""
        if (selNatal) return A.cuerpos[i] + " natal de " + n + "\n" + A.posTexto(b.g) + ", casa " + b.h + r
        return A.cuerpos[i] + " en tránsito, " + A.posTexto(b.g) + r + "\n" + (centro >= 0 ? "Casa natal " + A.casaDe(b.g, natales[centro].cusp) + ", casa del momento " : "Casa ") + b.h
    }
    function pieNormal() {
        if (aviso !== "") return aviso
        if (grabador.activo) return grabador.paso && grabador.paso.voz ? grabador.paso.voz : centro >= 0 ? "Carta de " + miPerfil.cartas[centro].params.n : ""
        if (sel >= 0) return detalle(sel)
        if (voz.actual) return voz.actual.t
        return (centro >= 0 ? "Adentro: " + miPerfil.cartas[centro].params.n + ". " : "") + lugar + "\n" + (pausado ? "En pausa. " : "") + "Próxima revisión: " + hora(momento + cada)
    }

    // --- Pantalla: siempre vertical, aunque la ventana quede apaisada ---
    Item {
        id: marco
        height: parent.height
        // Mientras se filma no cambia la parte de la ventana que ocupa: es la que toma el video
        width: grabador.filmando && grabador.ventana ? parent.width * grabador.parte.width : app.franja ? Math.min(parent.width, Math.round(parent.height * 9 / 16)) : parent.width

    Item {
        id: hoja
        anchors.centerIn: parent
        // El 90% de la pantalla, y en el video 15% menos: en TikTok y YouTube los bordes los tapan los botones y los títulos
        readonly property real escala: 0.9 * (grabador.filmando ? grabador.achique : 1)
        height: parent.height * escala
        width: Math.min(parent.width, parent.height * 0.75) * escala
        readonly property real libre: R.medidas(width, height).textos    // alto que queda para los textos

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
                pos = R.dibujar(ctx, { w: width, h: height, cielo: app.carta, natal: app.centro >= 0 ? app.natales[app.centro] : null,
                                    selT: app.sel >= 0 ? (app.selNatal ? -1 : app.sel) : app.hablaT, selN: app.sel >= 0 ? (app.selNatal ? app.sel : -1) : app.hablaN,
                                    trazo: app.sel >= 0 ? '' : I.color(A, app.hablaA), avance: app.avance, A: A, G: G })
            }
        }
        Image {
            anchors.centerIn: parent
            width: hoja.width > 0 ? R.medidas(hoja.width, hoja.height).mundo : 0
            height: width
            visible: app.carta !== null
            source: "imgs/mundo.png"
            opacity: app.pausado && !grabador.activo ? 0.5 : 1.0
            Accessible.role: Accessible.Button
            Accessible.name: app.pausado ? "En pausa. Tocá para seguir con los relatos" : "Pausar los relatos"
            Accessible.onPressAction: app.playPausa()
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
            color: app.sel < 0 && app.aviso === "" && app.hablaA >= 0 ? I.color(A, app.hablaA)
                 : app.sel >= 0 || voz.actual || grabador.activo || app.aviso !== "" ? '#FBE103' : 'white'
            text: app.carta ? app.pieNormal() : ""
        }
        MouseArea {
            anchors.fill: parent
            onClicked: function (mouse) {
                if (app.falla) { app.cargar(); return }
                if (!app.carta) return
                let dx = mouse.x - width / 2, dy = mouse.y - height / 2
                if (Math.sqrt(dx * dx + dy * dy) < R.medidas(width, height).mundo * 0.85) { app.playPausa(); return }
                let m = null, d = 1e9
                for (let i = 0; i < lienzo.pos.length; i++) {
                    let p = lienzo.pos[i], q = Math.sqrt((p.x - mouse.x) * (p.x - mouse.x) + (p.y - mouse.y) * (p.y - mouse.y))
                    if (q < p.r && q < d) { d = q; m = p }
                }
                if (!m || (m.i === app.sel && m.n === app.selNatal)) app.sel = -1
                else { app.selNatal = m.n; app.sel = m.i }
                lienzo.requestPaint()
            }
        }
    }
    // Botón de configuración, arriba a la derecha
    Rectangle {
        id: bConfig
        visible: app.carta !== null && !grabador.activo
        width: Math.max(28, Math.min(hoja.width * 0.1, hoja.libre * 0.85))
        height: width
        x: hoja.x + hoja.width * 0.97 - width
        y: hoja.y + Math.max(0, hoja.libre - height)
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
    Text {
        anchors.centerIn: parent
        width: parent.width * 0.9
        visible: text !== ""
        text: app.estado
        color: 'white'
        font.pixelSize: Math.min(marco.width, marco.height) * 0.06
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
    Grabador {
        id: grabador
        anchors.fill: parent
        fs: Math.min(marco.width, marco.height * 0.6) * 0.05
        onMostrar: function (paso) {
            if (paso.c >= 0 && paso.c !== app.centro) app.ponerMapa(paso.c)
            app.resaltar(paso.i, paso.k, paso.a)
        }
        onTermino: function (texto, malo) {
            app.resaltar(-1, -1)
            app.aplicar()
            app.avisar(texto)
        }
        onReiniciar: {
            app.resaltar(-1, -1)
            app.aplicar()
            app.avisar("El plugin para grabar ya está actualizado. Falta reiniciar Runik para usarlo. Zoolink se abre solo, y ahí podés grabar.", "REINICIAR")
        }
    }
    DialogoVideo {
        id: dialogo
        anchors.fill: parent
        perfil: miPerfil
        onGrabar: function (cartas, fecha) { app.grabar(cartas, fecha) }
    }
    Aviso {
        id: cartel
        anchors.fill: parent
        onCerrado: { voz.finAviso(); if (!app.pausado && !voz.hablando && (app.pendiente || ajustes.vigilia)) tVuelta.restart() }
        onElegida: unik.reiniciar("folder=" + app.carpetaApp())
    }
    // F5: descargar la última versión de Zoolink y volver a abrirla. La voz se detiene mientras pregunta
    Actualizacion {
        id: actualizacion
        fs: Math.min(marco.width, marco.height * 0.6) * 0.05
        permitido: !grabador.activo && !tCambio.running
        onAbiertoChanged: {
            if (abierto) voz.decirAviso("¿Actualizar Zoolink?")
            else if (!cartel.visible) { voz.finAviso(); if (!app.pausado && !config.visible && !dialogo.visible && !voz.hablando && (app.pendiente || ajustes.vigilia)) tVuelta.restart() }
        }
    }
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
}
