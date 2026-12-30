import QtQuick

// Dice una lista de textos, uno detrás del otro, con la voz de Android (Qt TextToSpeech).
// El import va en createQmlObject para que la app abra aunque la APK no tenga ese módulo.
Item {
    id: r
    visible: false
    property var tts: null
    property bool falta: false            // esta APK no tiene voz
    property var cola: []
    property var actual: null             // lo que está diciendo
    readonly property bool hablando: actual !== null || cola.length > 0
    property bool pausada: false          // la lista queda guardada, y al seguir repite lo que se cortó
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

    function decir(lista) { callar(); if (tts) cola = lista.slice() }
    function callar() { cola = []; actual = null; if (tts && tts.state === 1) tts.stop() }

    function pausar() {
        pausada = true
        if (actual) { cola = [actual].concat(cola); actual = null }
        if (tts && tts.state === 1) tts.stop()
    }
    function seguir() { pausada = false }

    // Estados: 0 lista, 1 hablando, 2 en pausa, 3 error, 4 preparando.
    // Se miran seguido, en lugar de confiar solo en las señales: si el motor de voz se saltea
    // un aviso, el relato sigue igual.
    Timer {
        interval: 250; repeat: true; running: r.hablando && !r.pausada && r.tts !== null
        onTriggered: {
            let e = r.tts.state, pasaron = Date.now() - r._desde
            if (r.actual) {
                if (e === 1) r._empezo = true
                if ((e === 1 || e === 4) && pasaron < 45000) return
                if (!r._empezo && pasaron < 4000) return
                r.actual = null
                if (!r.cola.length) { r.termino(); return }
            }
            if (e === 1 && pasaron < 45000) return
            let L = r.cola.slice(), x = L.shift()
            r.cola = L
            r._empezo = false
            r._desde = Date.now()
            r.actual = x
            r.empieza(x)
            r.tts.say(x.t)
        }
    }
}
