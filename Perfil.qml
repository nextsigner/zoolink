import QtQuick
import QtCore

// Perfil del usuario de Runik: perfil_<nombre>.json, con las cartas que hay que revisar.
// Se busca primero en Documents/Zoolink del celular y después en la carpeta perfiles de la app.
QtObject {
    id: r
    property string usuario: ""
    property string archivo: ""
    property var cartas: []            // [{params, exts, actual}]: como los archivos de zoolv6, más el lugar actual
    property string problema: ""

    // El mismo nombre que usan Runik y Juegos (UsuarioRunik.qml)
    property Settings _runik: Settings { category: "runik-usuario" }

    function _leer(f) {
        try {
            if (!unik.fileExist(f)) return null
            return JSON.parse('' + unik.getFile(f))
        } catch (e) { problema = "El archivo " + f + " está mal escrito: " + e; return null }
    }
    function cargar() {
        problema = ""; cartas = []
        usuario = String(_runik.value("nombre", "") || "").trim()
        if (usuario === "") { problema = "Runik todavía no tiene tu nombre de usuario."; return }
        archivo = "perfil_" + usuario.replace(/[\/\\]/g, "") + ".json"
        let app = decodeURIComponent(('' + Qt.resolvedUrl("perfiles")).replace("file://", ""))
        let j = _leer(unik.getPath(3) + "/Zoolink/" + archivo) || _leer(app + "/" + archivo)
        if (!j) { if (problema === "") problema = "No hay un perfil para " + usuario + ". Falta el archivo " + archivo + "."; return }
        let L = []
        for (let i = 0; i < (j.cartas || []).length; i++) {
            let p = j.cartas[i] ? j.cartas[i].params : null
            if (!p) continue
            for (const n of ['d', 'm', 'a', 'h', 'min', 'gmt', 'lat', 'lon', 'alt']) p[n] = Number(p[n]) || 0
            p.n = String(p.n || "Sin nombre"); p.c = String(p.c || "")
            // Dónde está la persona ahora (opcional): {c, lat, lon, alt}
            let a = j.cartas[i].actual
            if (a) { for (const n of ['lat', 'lon', 'alt']) a[n] = Number(a[n]) || 0; a.c = String(a.c || "") }
            L.push(j.cartas[i])
        }
        cartas = L
        if (!L.length) problema = "El perfil " + archivo + " no tiene cartas."
    }
    // Para recordar cuáles se apagaron aunque cambie el orden
    function clave(i) { let p = cartas[i].params; return p.n + "|" + p.d + "/" + p.m + "/" + p.a }
}
