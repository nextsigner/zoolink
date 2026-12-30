import QtQuick

// Avisos por Pushover (https://pushover.net) al celular de Ricardo, como en Juegos y zoolv4.
QtObject {
    id: r
    // alTerminar(ok)
    function enviar(titulo, mensaje, alTerminar) {
        let x = new XMLHttpRequest()
        x.open("POST", "https://api.pushover.net/1/messages.json", true)
        x.setRequestHeader("Content-type", "application/x-www-form-urlencoded")
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status !== 200) console.log("Pushover: no se pudo enviar (" + x.status + ") " + x.responseText)
            alTerminar(x.status === 200)
        }
        x.send("token=ay2sevo1e8h4hefhb8bck7gja5i5zy&user=udj7y27mkawju5mtmph7r7qxr6ng7b&title=" + encodeURIComponent(titulo) + "&message=" + encodeURIComponent(mensaje))
    }
}
