import QtQuick

// Dice una lista de textos, uno detrás del otro, con la voz de Android (Qt TextToSpeech) o, si se eligió
// una salida de audio, con la de runik-acm-plugin (Sonido.qml).
// El import va en createQmlObject para que la app abra aunque la APK no tenga ese módulo.
Item {
    id: r
    visible: false
    property var tts: null
    property var acm: null                // Voz de runik-acm-plugin, o null
    property bool porAcm: false           // hablar por la salida elegida
    readonly property bool _conAcm: porAcm && acm !== null
    property bool falta: false            // esta APK no tiene voz
    property var cola: []
    property var actual: null             // lo que está diciendo
    readonly property bool hablando: actual !== null || cola.length > 0
    property bool pausada: false          // la lista queda guardada, y al seguir repite lo que se cortó
    property real espera: 0               // segundos de silencio entre un texto y otro
    property real _fin: 0                 // cuándo terminó de decir el actual, o 0
    property bool _empezo: false
    property real _desde: 0
    signal empieza(var item)
    signal termino()

    Component.onCompleted: {
        try {
            tts = Qt.createQmlObject('import QtTextToSpeech; TextToSpeech { }', r, 'tts')
            try { tts.locale = Qt.locale('es_AR') } catch (e) { }
            tts.stateChanged.connect(function () { if (r.tts && r.tts.state === 1) r._empezo = true })
        } catch (e) { falta = true; console.log('Zoolink, voz: ' + e) }
    }
    Component.onDestruction: if (tts) tts.stop()

    function decir(lista) { callar(); if (tts || acm) cola = lista.slice() }
    function callar() { cola = []; actual = null; _fin = 0; if (!avisando) _parar() }

    function pausar() {
        pausada = true
        if (actual && !_fin) cola = [actual].concat(cola)
        actual = null
        _fin = 0
        _parar()
    }
    // Un aviso (Aviso.qml): corta el relato y lo dice en el momento, aunque esté en pausa. Al cerrarlo, finAviso()
    property bool avisando: false
    function decirAviso(texto) {
        if (!avisando) _antes = pausada
        if (!pausada) pausar(); else _parar()
        avisando = true
        tAviso.texto = texto
        tAviso.restart()
    }
    property bool _antes: false            // si ya estaba en pausa antes del aviso
    function finAviso() {
        if (!avisando) return
        tAviso.stop()
        avisando = false
        _parar()
        pausada = _antes
    }
    // Da tiempo a que la voz termine de cortar lo que decía
    Timer {
        id: tAviso
        property string texto: ""
        interval: 350
        onTriggered: {
            if (r._conAcm) r.acm.decir(texto)
            else if (r.tts) r.tts.say(texto)
            else if (typeof accesibilidad !== "undefined") accesibilidad.decir(texto)
        }
    }
    function _parar() {
        if (tts && tts.state === 1) tts.stop()
        if (acm && acm.hablando) acm.callar()
    }
    function _ocupada() {
        if (_conAcm) return acm.hablando
        return tts !== null && (tts.state === 1 || tts.state === 4)
    }
    // Dice esto ya, y después sigue con lo que venía
    function intercalar(texto) {
        let L = actual && !_fin ? [actual].concat(cola) : cola
        callar()
        cola = [{ t: texto, c: -1, i: -1, k: -1 }].concat(L)
    }
    function seguir() { pausada = false }

    // Estados: 0 lista, 1 hablando, 2 en pausa, 3 error, 4 preparando.
    // Se miran seguido, en lugar de confiar solo en las señales: si el motor de voz se saltea
    // un aviso, el relato sigue igual.
    Timer {
        interval: 250; repeat: true; running: r.hablando && !r.pausada && (r.tts !== null || r._conAcm)
        onTriggered: {
            let ocupada = r._ocupada(), pasaron = Date.now() - r._desde
            if (r.actual && !r._fin) {
                if (ocupada) r._empezo = true
                if (ocupada && pasaron < 45000) return
                if (!r._empezo && pasaron < 4000) return
                r._fin = Date.now()
            }
            if (r.actual) {
                // Durante la espera sigue marcado el cuerpo del que se habló
                if (r.cola.length && Date.now() - r._fin < r.espera * 1000) return
                r.actual = null
                r._fin = 0
                if (!r.cola.length) { r.termino(); return }
            }
            if (ocupada && pasaron < 45000) return
            let L = r.cola.slice(), x = L.shift()
            r.cola = L
            r._empezo = false
            r._desde = Date.now()
            r.actual = x
            r.empieza(x)
            if (r._conAcm) r.acm.decir(x.t); else r.tts.say(x.t)
        }
    }
}
