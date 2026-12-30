import QtQuick

// Botón blanco sobre negro. fs: tamaño de la letra
Rectangle {
    id: b
    property real fs: 20
    property string texto: ""
    property string dice: texto            // para TalkBack
    signal tocado()
    width: fs * 2.6
    height: fs * 2.6
    radius: fs * 0.3
    color: zona.pressed ? 'white' : 'black'
    border.color: 'white'
    border.width: 2
    Text { anchors.centerIn: parent; text: b.texto; color: zona.pressed ? 'black' : 'white'; font.pixelSize: b.fs * 1.2; font.bold: true; Accessible.ignored: true }
    MouseArea { id: zona; anchors.fill: parent; onClicked: b.tocado() }
    Accessible.role: Accessible.Button
    Accessible.name: dice
    Accessible.onPressAction: b.tocado()
}
