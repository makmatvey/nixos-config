import QtQuick

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#090d11"
    property date now: new Date()
    property bool busy: false
    property string errorMessage: ""
    property string confirmAction: ""
    readonly property real scaleFactor: Math.min(1.4, width / 1920, height / 1080)

    function login() {
        if (busy || password.text.length === 0 || username.text.trim().length === 0)
            return
        confirmAction = ""
        errorMessage = ""
        busy = true
        sddm.login(username.text.trim(), password.text, Math.max(0, sessionModel.lastIndex))
        password.clear()
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.errorMessage = "Sign-in failed. Try again."
            password.forceActiveFocus()
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Image {
        anchors.fill: parent
        source: "background.png"
        fillMode: Image.PreserveAspectCrop
        smooth: true
        opacity: 0.82
    }

    Item {
        anchors.centerIn: parent
        width: root.width / root.scaleFactor
        height: root.height / root.scaleFactor
        scale: root.scaleFactor

        Rectangle {
            anchors.centerIn: parent
            width: 450
            height: 554
            radius: 38
            color: "#d9071523"
            border.color: "#6b9ddaf6"

            Rectangle {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -182
                width: 100
                height: 100
                radius: 50
                color: "#c9163048"
                border.color: "#669bdcff"
                Image {
                    anchors.centerIn: parent
                    width: 64
                    height: 64
                    source: "snowflake.png"
                    smooth: true
                }
            }

            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -63
                text: Qt.formatTime(root.now, "HH:mm")
                color: "#f1f8ff"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 96
            }
            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 9
                text: Qt.formatDate(root.now, "dddd, dd MMMM")
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 21
                color: "#b2dcf3"
            }
            TextInput {
                id: username
                text: userModel.lastUser || "makmatvey"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 20
                color: activeFocus ? "#96d9ff" : "#e0edf8"
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 83
                horizontalAlignment: TextInput.AlignHCenter
                width: 280
                clip: true
                readOnly: root.busy
                selectByMouse: true
                onAccepted: password.forceActiveFocus()
                onTextChanged: password.clear()
                KeyNavigation.tab: password
            }
            Rectangle {
                id: field
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 146
                width: 348
                height: 58
                radius: 29
                color: "#e610283b"
                border.color: root.errorMessage ? "#ff9da6" : password.activeFocus ? "#94dfff" : "#465967"

                TextInput {
                    id: password
                    anchors.fill: parent
                    anchors.leftMargin: 22
                    anchors.rightMargin: 62
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: TextInput.AlignHCenter
                    clip: true
                    color: "#ebf5ff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 22
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    cursorDelegate: Rectangle { width: 2; color: password.text.length ? "#94dfff" : "transparent" }
                    readOnly: root.busy
                    focus: true
                    onAccepted: root.login()
                    onTextChanged: root.errorMessage = ""
                    KeyNavigation.tab: username
                    Keys.onEscapePressed: clear()
                }
                Text {
                    anchors.centerIn: parent
                    visible: password.text.length === 0
                    text: root.busy ? "Signing in…" : "Password"
                    color: "#d3e2ed"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 18
                }
                Rectangle {
                    width: 40
                    height: 40
                    radius: 20
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: submit.containsMouse ? "#bde8ff" : "#8fceef"
                    Text {
                        anchors.centerIn: parent
                        text: "→"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 25
                        color: "#0b1620"
                    }
                    MouseArea {
                        id: submit
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.login()
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 215
                color: root.errorMessage ? "#ffb1b8" : "#9fbdd2"
                text: root.errorMessage || "US / RU   ·   Alt + Shift"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 15
            }
        }

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 88
            anchors.bottomMargin: 70
            spacing: 15
            Repeater {
                model: ["Restart", "Shut down"]
                delegate: Rectangle {
                    required property string modelData
                    readonly property bool armed: root.confirmAction === modelData
                    visible: modelData === "Restart" ? sddm.canReboot : sddm.canPowerOff
                    width: actionText.implicitWidth + 42
                    height: 46
                    radius: 15
                    color: action.containsMouse ? "#314352" : "#da141d25"
                    border.color: armed ? "#ffc7ad" : "#415564"
                    Text {
                        id: actionText
                        anchors.centerIn: parent
                        text: parent.armed ? "Confirm " + parent.modelData.toLowerCase() : parent.modelData
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 16
                        color: "#e3eff8"
                    }
                    MouseArea {
                        id: action
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!parent.armed) {
                                root.confirmAction = parent.modelData
                                resetAction.restart()
                            } else if (parent.modelData === "Restart") {
                                sddm.reboot()
                            } else {
                                sddm.powerOff()
                            }
                        }
                    }
                }
            }
        }
        Timer {
            id: resetAction
            interval: 3500
            onTriggered: root.confirmAction = ""
        }
    }
    Component.onCompleted: password.forceActiveFocus()
}
