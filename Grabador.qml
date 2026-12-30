import QtQuick
import "js/Guion.js" as Guion

// Ctrl+G: graba en Descargas un video con el repaso de las cartas activas, como en la aplicación Judo. Antes, DialogoVideo.qml.
// El orden está en js/Guion.js; la pantalla y la voz las graba runik-stream-plugin.
// Tapa todo mientras trabaja: así ningún toque cambia lo que se está grabando.
Item {
    id: g
    property real fs: 20
    property bool activo: false              // desde Ctrl+G hasta que el archivo queda guardado
    property bool filmando: false            // ya se ve como en el video, sin carteles
    property var ventana: null               // si no es null, se graba solo esa ventana, sin capturar la pantalla
    property rect parte: Qt.rect(0, 0, 1, 1) // y qué parte de ella, de 0 a 1
    property var pasos: []
    property string nombre: ""               // del archivo
    property var paso: null                  // el que se ve
    property string cartel: ""               // qué está haciendo, antes de empezar
    property var plugin: null
    property var guion: null
    readonly property string nombrePlugin: "runik-stream-plugin"
    signal mostrar(var paso)
    signal termino(string texto, bool malo)

    visible: activo

    function empezar(lista, archivo) {
        if (activo) return
        pasos = lista
        nombre = archivo
        activo = true
        filmando = false
        paso = null
        cartel = "Preparando la grabación…"
        if (plugin) { prepararVoz(); return }
        if (typeof plugins === "undefined") { terminar("", "Esta versión de Runik no puede grabar. Instalá la última."); return }
        if (plugins.cargar(nombrePlugin) && crear()) { prepararVoz(); return }
        // No está, o es una versión anterior, sin grabación
        cartel = "Descargando lo que hace falta para grabar…"
        plugins.instalar(nombrePlugin)
    }
    Connections {
        target: typeof plugins !== "undefined" ? plugins : null
        function onInstalado(nombre, ok, error) {
            if (nombre !== g.nombrePlugin || !g.activo || g.plugin) return
            if (!ok) g.terminar("", "No se pudo descargar el plugin para grabar. " + error)
            else if (g.crear()) g.prepararVoz()
            else g.terminar("", "El plugin para grabar se actualizó. Cerrá Runik del todo, volvé a abrirlo y probá otra vez.")
        }
    }
    function crear() {
        let p = null
        try { p = Qt.createQmlObject("import runik.Stream; Grabacion { }", g, "grabacion") }
        catch (e) { console.log("Zoolink, grabar: " + e); return false }
        p.vozLista.connect(function (error) {
            if (!g.activo) return
            if (error !== "") g.terminar("", error)
            else g.pedirPantalla()
        })
        p.estadoChanged.connect(function () {
            if (!g.activo || p.estado !== "preparando") return
            g.cartel = ""
            g.paso = { placa: { renglones: [], pie: "" } }     // el video ya empieza en negro
            g.filmando = true
        })
        p.iniciada.connect(function () { if (g.activo && g.guion) g.guion.empezar() })
        p.dicho.connect(function (i) { if (g.guion) g.guion.dijo(i) })
        p.terminada.connect(function (archivo, error) { if (g.activo) g.terminar(archivo, error) })
        plugin = p
        return true
    }
    function prepararVoz() {
        if (ventana && typeof plugin.iniciarVentana !== "function") {
            terminar("", "Para grabar en el escritorio hace falta runik-stream-plugin 1.2.0. Abrí demo-stream en Runik con Actualizar, cerrá Runik del todo y volvé a abrirlo.")
            return
        }
        cartel = "Preparando la voz…"
        plugin.velocidad = -0.1
        plugin.prepararVoz(Guion.textos(pasos))
    }
    function pedirPantalla() {
        guion = Guion.crear(pasos, {
            mostrar: function (p) { g.paso = p; g.mostrar(p) },
            decir: function (i) { g.plugin.decir(i) },
            esperar: function (ms) { tiempo.interval = ms; tiempo.restart() },
            terminar: function () { g.plugin.detener() }
        })
        plugin.cuadros = 30
        plugin.kbps = 9000
        if (ventana) {
            // La forma del video es la de la app, en 1920 de alto
            cartel = ""
            plugin.alto = 1920
            plugin.ancho = Math.max(160, Math.round(1920 * width / height / 16) * 16)
            if (!plugin.iniciarVentana(nombre, ventana, parte.x, parte.y, parte.width, parte.height)) terminar("", plugin.error)
            return
        }
        cartel = "Aceptá el cartel de Android para grabar la pantalla."
        // El video tiene la forma de la pantalla
        plugin.ancho = 1080
        plugin.alto = Math.min(2560, Math.round(1080 * Math.max(Screen.width, Screen.height) / Math.min(Screen.width, Screen.height) / 16) * 16)
        if (!plugin.iniciar(nombre)) terminar("", plugin.error)
    }
    Timer { id: tiempo; onTriggered: if (g.guion) g.guion.pasoTiempo() }

    function cancelar() {
        if (!activo) return
        if (plugin && plugin.activa) plugin.cancelar()      // sigue en terminada()
        else {
            if (plugin) plugin.cancelar()
            terminar("", "Se canceló la grabación")
        }
    }
    function terminar(archivo, error) {
        if (!activo) return
        tiempo.stop()
        if (guion) guion.parar()
        guion = null
        activo = false
        filmando = false
        paso = null
        cartel = ""
        if (error !== "") termino(error, true)
        else termino("Video guardado en Descargas: " + archivo.substring(archivo.lastIndexOf("/") + 1), false)
    }
    Component.onDestruction: if (activo && plugin) plugin.cancelar()
    Connections {
        target: Qt.application
        function onStateChanged() {
            // Si se pasa a otra aplicación, el video mostraría otra cosa
            if (g.filmando && !g.ventana && Qt.application.state === Qt.ApplicationSuspended) g.cancelar()
        }
    }

    MouseArea { anchors.fill: parent; preventStealing: true }

    component Letra: Text {
        color: "white"
        font.bold: true
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
    }
    Rectangle {
        anchors.centerIn: parent
        visible: g.cartel !== ""
        width: parent.width * 0.88
        height: tCartel.height + g.fs * 2.4
        radius: g.fs * 0.5
        color: "black"
        border.width: 2
        border.color: "white"
        Letra { id: tCartel; anchors.centerIn: parent; width: parent.width - g.fs * 2; text: g.cartel; font.pixelSize: g.fs * 1.3 }
    }
    // Las placas del principio y del final
    Rectangle {
        id: fondo
        readonly property var datos: g.paso && g.paso.placa ? g.paso.placa : null
        anchors.fill: parent
        visible: datos !== null
        color: "black"
        Column {
            anchors.centerIn: parent
            width: parent.width * 0.88
            spacing: g.fs * 1.4
            Repeater {
                model: fondo.datos ? fondo.datos.renglones : []
                Letra { required property var modelData; width: parent.width; text: modelData[0]; font.pixelSize: g.fs * modelData[1] }
            }
        }
        Letra {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: parent.height * 0.14        // más abajo lo tapan TikTok y YouTube
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.88
            text: fondo.datos ? fondo.datos.pie : ""
            font.pixelSize: g.fs * 1.3
        }
    }
}
