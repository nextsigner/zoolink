import QtQuick
import "js/Fechas.js" as F

// Antes de grabar (Ctrl+G): de qué momento es el video y qué cartas repasa.
Rectangle {
    id: r
    color: 'black'
    visible: false
    property var perfil
    property real fs: Math.min(width, height * 0.6) * 0.055
    property bool ahora: true
    property var elegidas: []              // una por carta del perfil
    property string error: ""
    // cartas: índices. fecha: null (ahora) o {a, m, d, h, min}, en hora de Argentina
    signal grabar(var cartas, var fecha)
    signal cancelado()

    // activas: las que se informan. hoy: {a, m, d, h, min}
    function abrir(activas, hoy) {
        let L = []
        for (let i = 0; i < perfil.cartas.length; i++) L.push(activas.indexOf(i) >= 0)
        elegidas = L
        error = ""
        ahora = true
        cFecha.text = F.fechaCorta(hoy)
        cHora.text = F.horaTexto(hoy)
        fl.contentY = 0
        visible = true
    }
    function cerrar() { visible = false; cFecha.soltar(); cHora.soltar(); Qt.inputMethod.hide() }
    function cancelar() { if (visible) { cerrar(); cancelado() } }
    function aceptar() {
        if (!visible) return
        let C = [], f = null
        for (let i = 0; i < elegidas.length; i++) if (elegidas[i]) C.push(i)
        if (!C.length) { error = "Elegí por lo menos un mapa."; return }
        if (!ahora) {
            let d = F.leerFecha(cFecha.text), h = F.leerHora(cHora.text)
            if (!d || d.a < 1200 || d.a > 2399) { error = "La fecha no es válida. Ejemplo: 20/6/1975"; cFecha.enfocar(); return }
            if (!h) { error = "La hora no es válida. Ejemplo: 23:04"; cHora.enfocar(); return }
            f = { a: d.a, m: d.m, d: d.d, h: h.h, min: h.min }
        }
        cerrar()
        grabar(C, f)
    }
    Shortcut { sequences: ["Return", "Enter"]; enabled: r.visible; onActivated: r.aceptar() }
    Shortcut { sequence: "Esc"; enabled: r.visible; onActivated: r.cancelar() }

    MouseArea { anchors.fill: parent }        // que los toques no lleguen al mapa

    component Txt: Text {
        color: 'white'
        font.pixelSize: r.fs
        font.bold: true
        wrapMode: Text.Wrap
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    component Campo: Rectangle {
        id: c
        property alias text: ti.text
        property string nombre: ""
        width: parent ? parent.width : 100
        height: r.fs * 2.8
        radius: r.fs * 0.3
        color: 'black'
        border.color: ti.activeFocus ? '#FBE103' : 'white'
        border.width: ti.activeFocus ? 4 : 2
        function enfocar() { ti.forceActiveFocus(); ti.selectAll() }
        function soltar() { ti.focus = false }
        Txt { id: eti; x: r.fs * 0.6; anchors.verticalCenter: parent.verticalCenter; text: c.nombre; Accessible.ignored: true }
        TextInput {
            id: ti
            anchors.left: eti.right
            anchors.leftMargin: r.fs * 0.6
            anchors.right: parent.right
            anchors.rightMargin: r.fs * 0.6
            height: parent.height
            verticalAlignment: TextInput.AlignVCenter
            color: 'white'
            selectionColor: 'white'
            selectedTextColor: 'black'
            font.pixelSize: r.fs * 1.2
            font.bold: true
            clip: true
            activeFocusOnTab: true
            inputMethodHints: Qt.ImhPreferNumbers | Qt.ImhNoPredictiveText
            onTextEdited: r.error = ""
            onAccepted: r.aceptar()
            Accessible.role: Accessible.EditableText
            Accessible.name: c.nombre
        }
    }

    Item {
        id: arriba
        width: parent.width
        height: r.fs * 5
        Txt { text: 'Grabar un video'; font.pixelSize: r.fs * 1.3; x: r.fs; anchors.bottom: parent.bottom; anchors.bottomMargin: r.fs }
    }
    Flickable {
        id: fl
        anchors.top: arriba.bottom
        anchors.bottom: abajo.top
        x: r.fs
        width: parent.width - r.fs * 2
        contentWidth: width
        contentHeight: lista.implicitHeight + r.fs
        clip: true
        Column {
            id: lista
            width: parent.width
            spacing: r.fs * 0.7
            Txt { width: parent.width; text: 'Momento de los tránsitos' }
            Opcion { fs: r.fs; texto: 'Fecha y hora actual'; si: r.ahora; onTocada: { r.ahora = true; r.error = "" } }
            Opcion { fs: r.fs; texto: 'Elegir otra'; detalle: 'En hora de Argentina'; si: !r.ahora; onTocada: { r.ahora = false; r.error = ""; cFecha.enfocar() } }
            Campo { id: cFecha; visible: !r.ahora; nombre: 'Fecha' }
            Campo { id: cHora; visible: !r.ahora; nombre: 'Hora' }
            Txt { width: parent.width; text: 'Mapas que se repasan' }
            Txt { width: parent.width; visible: text !== ''; text: r.perfil ? r.perfil.problema : ''; color: '#FBE103' }
            Repeater {
                model: r.perfil ? r.perfil.cartas : []
                delegate: Opcion {
                    required property int index
                    required property var modelData
                    fs: r.fs
                    texto: modelData.params.n
                    detalle: modelData.params.d + '/' + modelData.params.m + '/' + modelData.params.a
                    si: r.elegidas[index] === true
                    onTocada: { let L = r.elegidas.slice(); L[index] = !L[index]; r.elegidas = L; r.error = "" }
                }
            }
        }
    }
    Column {
        id: abajo
        anchors.bottom: parent.bottom
        anchors.bottomMargin: r.fs * 2 + (Qt.inputMethod.visible ? Qt.inputMethod.keyboardRectangle.height / Screen.devicePixelRatio : 0)
        x: r.fs
        width: parent.width - r.fs * 2
        spacing: r.fs * 0.6
        Txt { width: parent.width; visible: text !== ''; text: r.error; color: '#FBE103' }
        Row {
            width: parent.width
            spacing: r.fs * 0.6
            Boton { fs: r.fs; width: (parent.width - r.fs * 0.6) / 2; texto: 'Cancelar'; onTocado: r.cancelar() }
            Boton { fs: r.fs; width: (parent.width - r.fs * 0.6) / 2; texto: 'GRABAR'; onTocado: r.aceptar() }
        }
    }
}
