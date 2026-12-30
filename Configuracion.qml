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
        Boton { fs: r.fs; texto: '−'; dice: 'Menos, ' + v.texto; anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: r.fs * 0.5; onTocado: v.cambiar(-1) }
        Txt { text: v.valor; font.pixelSize: r.fs * 1.2; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: r.fs * 1.1 }
        Boton { fs: r.fs; texto: '+'; dice: 'Más, ' + v.texto; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: r.fs * 0.5; onTocado: v.cambiar(1) }
    }

    Item {
        id: arriba
        width: parent.width
        height: r.fs * 5
        Txt { text: 'Configuración'; font.pixelSize: r.fs * 1.3; anchors.left: parent.left; anchors.leftMargin: r.fs; anchors.bottom: parent.bottom; anchors.bottomMargin: r.fs }
        Boton { fs: r.fs; texto: '✕'; dice: 'Cerrar la configuración'; anchors.right: parent.right; anchors.rightMargin: r.fs; anchors.bottom: parent.bottom; anchors.bottomMargin: r.fs * 0.5; onTocado: r.cerrar() }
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
                    fs: r.fs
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
                fs: r.fs
                texto: 'Vigilia'
                detalle: 'La voz dice sin parar las posiciones de todos los cuerpos, haya o no algo que informar'
                si: r.cfg.vigilia
                onTocada: r.cfg.vigilia = !r.cfg.vigilia
            }
            Opcion {
                fs: r.fs
                texto: 'Informe por Pushover'
                detalle: 'Llega al celular de Ricardo Martín cuando aparece un aspecto nuevo'
                si: r.cfg.pushover
                onTocada: r.cfg.pushover = !r.cfg.pushover
            }
            Valor {
                texto: 'Espera entre la descripción de un cuerpo y otro'
                valor: r.cfg.espera + (r.cfg.espera === 1 ? ' segundo' : ' segundos')
                onCambiar: function (n) { r.cfg.espera = r.pasar([0, 1, 2, 3, 4, 5, 6, 8, 10, 15, 20, 30], r.cfg.espera, n) }
            }
            Txt { width: parent.width; text: 'Mapa' }
            Opcion {
                fs: r.fs
                texto: 'Mapa del momento en el lugar de nacimiento'
                detalle: 'Para las casas de afuera. Si no, se calculan en el lugar actual de la persona, o en Buenos Aires si el perfil no lo dice'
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
            Txt { width: parent.width; text: 'Teclas, desde el mapa:\nCtrl + G: grabar un video.\nCtrl + S: cambiar por dónde sale la voz.\nCtrl + P: en un escritorio, ventana vertical a la izquierda.'; font.pixelSize: r.fs * 0.85 }
        }
    }
}
