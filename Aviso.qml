import QtQuick

// Aviso importante: letra grande, lo dice la voz y queda hasta que se cierra.
// abrir(texto, accion): "accion" es el nombre de un segundo botón, el primero en pantalla, o "" si no hace falta.
Rectangle {
    id: r
    color: 'black'
    visible: false
    property real fs: Math.min(width, height * 0.6) * 0.055
    property string texto: ""
    property string accion: ""
    signal elegida()                       // tocó el botón de la acción
    signal cerrado()

    function abrir(t, a) {
        texto = t
        accion = a || ""
        fl.contentY = 0
        visible = true
    }
    function cerrar() { if (visible) { visible = false; cerrado() } }
    function aceptar() { let a = accion !== ""; cerrar(); if (a) elegida() }
    Shortcut { sequences: ["Return", "Enter"]; autoRepeat: false; enabled: r.visible; onActivated: r.aceptar() }
    Shortcut { sequence: "Esc"; autoRepeat: false; enabled: r.visible; onActivated: r.cerrar() }

    MouseArea { anchors.fill: parent }        // que los toques no lleguen al mapa
    Flickable {
        id: fl
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: botones.top; margins: r.fs }
        contentHeight: Math.max(height, t.height)
        clip: true
        Text {
            id: t
            width: parent.width
            y: Math.max(0, (fl.height - height) / 2)
            text: r.texto
            color: 'white'
            font.pixelSize: r.fs * 1.6
            font.bold: true
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            Accessible.role: Accessible.StaticText
            Accessible.name: text
        }
    }
    Column {
        id: botones
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: r.fs }
        spacing: r.fs * 0.7
        Boton { visible: r.accion !== ""; width: parent.width; fs: r.fs * 1.4; texto: r.accion; onTocado: r.aceptar() }
        Boton { width: parent.width; fs: r.fs * 1.4; texto: "CERRAR"; onTocado: r.cerrar() }
    }
}
