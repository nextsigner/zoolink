import QtQuick

// Renglón con SÍ o NO. fs: tamaño de la letra
Rectangle {
    id: o
    property real fs: 20
    property string texto: ""
    property string detalle: ""
    property bool si: false
    signal tocada()
    width: parent ? parent.width : 100
    height: Math.max(col.implicitHeight, caja.height) + fs
    radius: fs * 0.3
    color: 'black'
    border.color: 'white'
    border.width: 2
    Column {
        id: col
        anchors.left: parent.left
        anchors.right: caja.left
        anchors.margins: o.fs * 0.6
        anchors.verticalCenter: parent.verticalCenter
        Text { width: parent.width; text: o.texto; color: 'white'; font.pixelSize: o.fs; font.bold: true; wrapMode: Text.Wrap; Accessible.ignored: true }
        Text { width: parent.width; visible: text !== ""; text: o.detalle; color: 'white'; font.pixelSize: o.fs * 0.75; font.bold: true; wrapMode: Text.Wrap; Accessible.ignored: true }
    }
    Rectangle {
        id: caja
        anchors.right: parent.right
        anchors.rightMargin: o.fs * 0.5
        anchors.verticalCenter: parent.verticalCenter
        width: o.fs * 3
        height: o.fs * 2
        radius: o.fs * 0.3
        color: o.si ? 'white' : 'black'
        border.color: 'white'
        border.width: 2
        Text { anchors.centerIn: parent; text: o.si ? 'SÍ' : 'NO'; color: o.si ? 'black' : 'white'; font.pixelSize: o.fs; font.bold: true; Accessible.ignored: true }
    }
    MouseArea { anchors.fill: parent; onClicked: o.tocada() }
    Accessible.role: Accessible.CheckBox
    Accessible.name: texto + (detalle !== "" ? ". " + detalle : "")
    Accessible.checkable: true
    Accessible.checked: si
    Accessible.onToggleAction: o.tocada()
    Accessible.onPressAction: o.tocada()
}
