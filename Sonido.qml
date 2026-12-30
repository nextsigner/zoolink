import QtQuick

// Por dónde sale la voz (Ctrl+S). Usa runik-acm-plugin, porque Android no deja elegir la salida de la voz común.
// Las opciones van en ronda: la que elija Android, cada salida conectada y el selector de Android, que es donde
// suelen aparecer las TV inalámbricas.
Item {
    id: r
    visible: false
    readonly property string nombre: "runik-acm-plugin"
    property string salida: ""             // clave de la elegida. Vacío: la que decida Android
    property var salidas: null
    property var voz: null                 // Voz del plugin, o null si no está cargado
    property bool _bajando: false
    signal cambio(string texto)            // para mostrar y decir por la salida nueva
    signal aviso(string texto)             // solo para mostrar

    // Al iniciar, si la última vez se había elegido una salida
    function restaurar() { if (salida !== "" && typeof plugins !== "undefined" && plugins.cargar(nombre)) crear() }

    function siguiente() {
        if (_bajando) return
        if (salidas) { rotar(); return }
        if (typeof plugins === "undefined") { aviso("Esta versión de Runik no permite elegir la salida del sonido."); return }
        if (plugins.cargar(nombre)) { if (crear()) rotar(); return }
        _bajando = true
        aviso("Descargando lo que hace falta para elegir la salida del sonido…")
        plugins.instalar(nombre)
    }
    Connections {
        target: typeof plugins !== "undefined" ? plugins : null
        function onInstalado(nombre, ok, error) {
            if (nombre !== r.nombre || !r._bajando) return
            r._bajando = false
            if (!ok) r.aviso("No se pudo elegir la salida del sonido. " + error)
            else if (r.crear()) r.rotar()
        }
    }
    function crear() {
        if (salidas) return true
        try {
            let s = Qt.createQmlObject("import runik.Acm; Salidas { }", r, "salidas")
            voz = Qt.createQmlObject("import runik.Acm; Voz { }", r, "vozAcm")
            voz.salida = salida
            // Si por ahí no se puede, se vuelve a la voz común
            voz.fallo.connect(function (error) { r.salida = ""; r.voz.salida = ""; r.aviso("No se pudo hablar por esa salida. " + error) })
            salidas = s
            return true
        } catch (e) { aviso("No se pudo elegir la salida del sonido: " + e); return false }
    }
    // La que sigue de "clave" en la lista: "" -> cada una -> null (el selector) -> ""
    function proxima(lista, clave) {
        if (clave === "") return lista.length ? lista[0].clave : null
        for (let i = 0; i < lista.length; i++) if (lista[i].clave === clave) return i + 1 < lista.length ? lista[i + 1].clave : null
        return ""        // se desconectó
    }
    property bool _enSelector: false
    function rotar() {
        salidas.revisar()
        let s = _enSelector ? "" : proxima(salidas.lista, salida)
        _enSelector = s === null
        salida = s || ""
        voz.salida = salida
        if (_enSelector) {
            if (salidas.abrirSelector()) aviso("Elegí la TV u otro aparato en la ventana de Android.")
            else aviso("Android no pudo abrir el selector de sonido.")
        } else cambio(salida === "" ? "Sonido: automático" : "Sonido: " + salidas.texto(salida))
    }
}
