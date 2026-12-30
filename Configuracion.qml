import QtQuick

// Pantalla completa de configuración. Todo se guarda en "cfg" (Settings de main.qml) apenas se toca.
Rectangle {
    id: r
    color: 'black'
    visible: false
    property var perfil
    property var cfg
    property bool sinVoz: false
    property real fs: Math.min(width, height * 0.6) * 0.055
    signal cerrada()

    function abrir() { fl.contentY = 0; visible = true }
    function cerrar() { visible = false; cerrada() }
    function pasar(lista, valor, n) {
        let i = lista.indexOf(valor)
        if (i < 0) i = 0
        return lista[Math.max(0, Math.min(lista.length - 1, i + n))]
    }

    MouseArea { anchors.fill: parent }        // que los toques no lleguen al mapa

    component Txt: Text {
        color: 'white'
        font.pixelSize: r.fs
        font.bold: true
        wrapMode: Text.Wrap
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    component Boton: Rectangle {
        id: b
        property string texto: ""
        property string dice: texto
        signal tocado()
        width: r.fs * 2.6
        height: r.fs * 2.6
        radius: r.fs * 0.3
        color: zona.pressed ? 'white' : 'black'
        border.color: 'white'
        border.width: 2
        Text { anchors.centerIn: parent; text: b.texto; color: zona.pressed ? 'black' : 'white'; font.pixelSize: r.fs * 1.2; font.bold: true; Accessible.ignored: true }
        MouseArea { id: zona; anchors.fill: parent; onClicked: b.tocado() }
        Accessible.role: Accessible.Button
        Accessible.name: dice
        Accessible.onPressAction: b.tocado()
    }
    // Renglón con SÍ o NO
    component Opcion: Rectangle {
        id: o
        property string texto: ""
        property string detalle: ""
        property bool si: false
        signal tocada()
        width: parent ? parent.width : 100
        height: Math.max(col.implicitHeight, caja.height) + r.fs
        radius: r.fs * 0.3
        color: 'black'
        border.color: 'white'
        border.width: 2
        Column {
            id: col
            anchors.left: parent.left
            anchors.right: caja.left
            anchors.margins: r.fs * 0.6
            anchors.verticalCenter: parent.verticalCenter
            Txt { width: parent.width; text: o.texto; Accessible.ignored: true }
            Txt { width: parent.width; visible: text !== ""; text: o.detalle; font.pixelSize: r.fs * 0.75; Accessible.ignored: true }
        }
        Rectangle {
            id: caja
            anchors.right: parent.right
            anchors.rightMargin: r.fs * 0.5
            anchors.verticalCenter: parent.verticalCenter
            width: r.fs * 3
            height: r.fs * 2
            radius: r.fs * 0.3
            color: o.si ? 'white' : 'black'
            border.color: 'white'
            border.width: 2
            Text { anchors.centerIn: parent; text: o.si ? 'SÍ' : 'NO'; color: o.si ? 'black' : 'white'; font.pixelSize: r.fs; font.bold: true; Accessible.ignored: true }
        }
        MouseArea { anchors.fill: parent; onClicked: o.tocada() }
        Accessible.role: Accessible.CheckBox
        Accessible.name: texto + (detalle !== "" ? ". " + detalle : "")
        Accessible.checkable: true
        Accessible.checked: si
        Accessible.onToggleAction: o.tocada()
        Accessible.onPressAction: o.tocada()
    }
    // Renglón con un valor que sube y baja
    component Valor: Rectangle {
        id: v
        property string texto: ""
        property string valor: ""
        signal cambiar(int n)
        width: parent ? parent.width : 100
        height: tv.implicitHeight + r.fs * 4
        radius: r.fs * 0.3
        color: 'black'
        border.color: 'white'
        border.width: 2
        Txt { id: tv; x: r.fs * 0.6; y: r.fs * 0.5; width: parent.width - r.fs * 1.2; text: v.texto }
        Boton { texto: '−'; dice: 'Menos, ' + v.texto; anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: r.fs * 0.5; onTocado: v.cambiar(-1) }
        Txt { text: v.valor; font.pixelSize: r.fs * 1.2; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: r.fs * 1.1 }
        Boton { texto: '+'; dice: 'Más, ' + v.texto; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: r.fs * 0.5; onTocado: v.cambiar(1) }
    }

    Item {
        id: arriba
        width: parent.width
        height: r.fs * 5
        Txt { text: 'Configuración'; font.pixelSize: r.fs * 1.3; anchors.left: parent.left; anchors.leftMargin: r.fs; anchors.bottom: parent.bottom; anchors.bottomMargin: r.fs }
        Boton { texto: '✕'; dice: 'Cerrar la configuración'; anchors.right: parent.right; anchors.rightMargin: r.fs; anchors.bottom: parent.bottom; anchors.bottomMargin: r.fs * 0.5; onTocado: r.cerrar() }
    }
    Flickable {
        id: fl
        anchors.top: arriba.bottom
        anchors.bottom: parent.bottom
        x: r.fs
        width: parent.width - r.fs * 2
        contentWidth: width
        contentHeight: lista.implicitHeight + r.fs * 3
        clip: true
        Column {
            id: lista
            width: parent.width
            spacing: r.fs * 0.7

            Txt { width: parent.width; text: 'Mapas de ' + (r.perfil && r.perfil.usuario !== '' ? r.perfil.usuario : 'tu perfil') + ' que se informan' }
            Txt { width: parent.width; visible: text !== ''; text: r.perfil ? r.perfil.problema : ''; color: '#FBE103' }
            Repeater {
                model: r.perfil ? r.perfil.cartas : []
                delegate: Opcion {
                    required property int index
                    required property var modelData
                    texto: modelData.params.n
                    detalle: modelData.params.d + '/' + modelData.params.m + '/' + modelData.params.a + ', ' + modelData.params.c
                    si: r.cfg.apagadas.indexOf('[' + r.perfil.clave(index) + ']') < 0
                    onTocada: {
                        let k = '[' + r.perfil.clave(index) + ']'
                        r.cfg.apagadas = si ? r.cfg.apagadas + k : r.cfg.apagadas.split(k).join('')
                    }
                }
            }
            Txt { width: parent.width; text: 'Avisos' }
            Txt { width: parent.width; visible: r.sinVoz; text: 'Esta APK de Runik no tiene voz: hay que instalar la última.'; color: '#FBE103' }
            Opcion {
                texto: 'Vigilia'
                detalle: 'La voz dice sin parar las posiciones de todos los cuerpos, haya o no algo que informar'
                si: r.cfg.vigilia
                onTocada: r.cfg.vigilia = !r.cfg.vigilia
            }
            Opcion {
                texto: 'Informe por Pushover'
                detalle: 'Llega al celular de Ricardo Martín cuando aparece un aspecto nuevo'
                si: r.cfg.pushover
                onTocada: r.cfg.pushover = !r.cfg.pushover
            }
            Txt { width: parent.width; text: 'Mapa' }
            Opcion {
                texto: 'Usar el lugar de la carta'
                detalle: 'El mapa se calcula en las coordenadas de la carta que se está revisando. Si no, en Buenos Aires'
                si: r.cfg.lugarDeCarta
                onTocada: r.cfg.lugarDeCarta = !r.cfg.lugarDeCarta
            }
            Valor {
                texto: 'Revisar cada'
                valor: r.cfg.minutos + (r.cfg.minutos === 1 ? ' minuto' : ' minutos')
                onCambiar: function (n) { r.cfg.minutos = r.pasar([1, 2, 3, 4, 5, 10, 15, 20, 30, 45, 60, 120], r.cfg.minutos, n) }
            }
            Valor {
                texto: 'Orbe: hasta qué distancia se informa un aspecto'
                valor: (r.cfg.orbeMin >= 60 ? (r.cfg.orbeMin / 60) + '°' : r.cfg.orbeMin + "'")
                onCambiar: function (n) { r.cfg.orbeMin = r.pasar([15, 30, 60, 120, 180, 300], r.cfg.orbeMin, n) }
            }
            Txt { width: parent.width; text: 'Ctrl + G, desde el mapa: graba un video con el repaso de los mapas activados'; font.pixelSize: r.fs * 0.85 }
        }
    }
}
