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
    property rect parte: Qt.rect(0, 0, 1, 1) // y qué parte de ella, de 0 a 1. Se mide recién al empezar a filmar
    readonly property real achique: 0.85     // todo lo que sale en el video, 15% más chico: los bordes los tapan TikTok y YouTube
    property var pasos: []
    property string nombre: ""               // del archivo
    property var paso: null                  // el que se ve
    property string cartel: ""               // qué está haciendo, antes de empezar
    property var plugin: null
    property var guion: null
    readonly property string nombrePlugin: "runik-stream-plugin"
    readonly property string versionMinima: "1.2.0"      // la primera con iniciarVentana()
    property bool bajando: false             // esperando que se descargue el plugin
    property bool bajado: false              // ya se descargó en esta sesión: no hace falta otra vez
    signal mostrar(var paso)
    signal termino(string texto, bool malo)
    signal reiniciar()                       // el plugin nuevo ya está, pero Runik tiene el anterior en uso

    visible: activo

    function empezar(lista, archivo) {
        if (activo) return
        pasos = lista
        nombre = archivo
        activo = true
        filmando = false
        paso = null
        cartel = "Preparando la grabación…"
        if (typeof plugins === "undefined") { terminar("", "Esta APK de Runik no puede grabar. Hay que instalar la última."); return }
        if (plugin && sirve()) { prepararVoz(); return }
        if (bajado && plugin) { pedirReinicio(); return }
        // Una librería ya cargada no se puede cambiar sin reiniciar Runik: si la del equipo es vieja, se actualiza antes de usarla
        if (!plugin && !vieja() && plugins.cargar(nombrePlugin) && crear() && sirve()) { prepararVoz(); return }
        cartel = "Actualizando el plugin para grabar…"
        bajando = true
        plugins.instalar(nombrePlugin)
    }
    function sirve() { return plugin !== null && typeof plugin.iniciarVentana === "function" }
    // ¿La versión descargada es anterior a la que hace falta? También true si no está
    function vieja() {
        try {
            let v = JSON.parse(unik.getFile(plugins.carpeta(nombrePlugin) + "/plugin.json")).version.split("."), m = versionMinima.split(".")
            for (let i = 0; i < 3; i++) if (Number(v[i]) !== Number(m[i])) return Number(v[i]) < Number(m[i])
            return false
        } catch (e) { return true }
    }
    function pedirReinicio() {
        terminar("", "")
        reiniciar()
    }
    Connections {
        target: typeof plugins !== "undefined" ? plugins : null
        function onInstalado(nombre, ok, error) {
            if (nombre !== g.nombrePlugin || !g.bajando) return
            g.bajando = false
            if (ok) g.bajado = true
            if (!g.activo) return
            if (!ok) g.terminar("", "No se pudo descargar el plugin para grabar, " + g.nombrePlugin + ". " + error)
            else if (g.plugin) g.pedirReinicio()
            else if (!g.crear()) g.pedirReinicio()          // lo había cargado otra aplicación
            else if (g.sirve()) g.prepararVoz()
            else g.pedirReinicio()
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
            // Al cerrarse el teclado del cuadro anterior la ventana cambia de alto: se espera a que quede quieta
            Qt.inputMethod.hide()
            tQuieta.medida = ""
            tQuieta.restart()
            return
        }
        cartel = "Aceptá el cartel de Android para grabar la pantalla."
        // El video tiene la forma de la pantalla
        plugin.ancho = 1080
        plugin.alto = Math.min(2560, Math.round(1080 * Math.max(Screen.width, Screen.height) / Math.min(Screen.width, Screen.height) / 16) * 16)
        if (!plugin.iniciar(nombre)) terminar("", plugin.error || "No se pudo empezar a grabar.")
    }
    Timer {
        id: tQuieta
        property string medida: ""
        property int veces: 0
        interval: 250
        repeat: true
        onTriggered: {
            let m = g.ventana.width + "x" + g.ventana.height + " " + g.width + "x" + g.height
            if (m !== medida) { medida = m; veces = 0; return }
            if (++veces < 4) return
            stop()
            g.filmarVentana()
        }
    }
    function filmarVentana() {
        // La forma del video es la de la app, en 1920 de alto
        cartel = ""
        parte = Qt.rect(0, 0, width / ventana.width, height / ventana.height)
        plugin.alto = 1920
        plugin.ancho = Math.max(160, Math.round(1920 * width / height / 16) * 16)
        if (!plugin.iniciarVentana(nombre, ventana, parte.x, parte.y, parte.width, parte.height)) terminar("", plugin.error || "No se pudo empezar a grabar.")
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
        tQuieta.stop()
        if (guion) guion.parar()
        guion = null
        activo = false
        filmando = false
        paso = null
        cartel = ""
        if (error !== "") termino(error, true)
        else if (archivo !== "") termino("Video guardado en Descargas: " + archivo.substring(archivo.lastIndexOf("/") + 1), false)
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
            width: parent.width * 0.88 * g.achique
            spacing: g.fs * 1.4 * g.achique
            Repeater {
                model: fondo.datos ? fondo.datos.renglones : []
                Letra { required property var modelData; width: parent.width; text: modelData[0]; font.pixelSize: g.fs * modelData[1] * g.achique }
            }
        }
        Letra {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: parent.height * 0.194       // más abajo lo tapan TikTok y YouTube
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.88 * g.achique
            text: fondo.datos ? fondo.datos.pie : ""
            font.pixelSize: g.fs * 1.3 * g.achique
        }
    }
    // El marco del video, sobre el borde y por encima de todo
    Rectangle {
        anchors.fill: parent
        visible: g.filmando
        color: "transparent"
        border.width: 2
        border.color: "white"
    }
}
