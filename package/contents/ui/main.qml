import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import "ollama.js" as Ollama

PlasmoidItem {
    id: root

    readonly property string serverUrl: Plasmoid.configuration.serverUrl.replace(/\/+$/, "")
    property string autoModel: ""  // first installed model, used when none is configured
    readonly property string modelName: Plasmoid.configuration.model || autoModel
    property var request: null     // the reply being streamed, if any
    property string note: ""
    signal restoreDraft(string text)

    onServerUrlChanged: autoModel = ""

    Plasmoid.icon: "dialog-messages"
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    toolTipMainText: "Ollama Chat"
    toolTipSubText: request ? "Thinking…" : (modelName || "Ollama")

    ListModel { id: chat }  // rows: {who: "user"|"assistant", body}

    function send(text) {
        text = text.trim();
        if (!text || request)
            return false;
        note = "";
        if (!modelName) {  // no model configured: look up the first installed one, then send
            var cancelled = false;
            request = { abort: function () { cancelled = true; } };
            Ollama.models(serverUrl, function (names) {
                if (cancelled)
                    return;
                request = null;
                if (!names.length) {
                    note = "No models found at " + serverUrl + ". Is Ollama running? Install a model with: ollama pull <model>";
                    restoreDraft(text);
                    return;
                }
                autoModel = names[0];
                send(text);
            });
            return true;
        }
        chat.append({ who: "user", body: text });
        var msgs = [{ role: "system", content: "Be concise." }];
        for (var i = 0; i < chat.count; i++)
            msgs.push({ role: chat.get(i).who, content: chat.get(i).body });
        chat.append({ who: "assistant", body: "" });
        var row = chat.count - 1;
        request = Ollama.chat(serverUrl + "/api/chat", modelName, msgs,
            function (s) { chat.setProperty(row, "body", chat.get(row).body + s); },
            function () { request = null; },
            function (err) {
                chat.remove(row - 1, 2);  // drop the failed exchange, put the text back to retry
                note = "Couldn't reach Ollama at " + serverUrl + " (" + err + "). Is it running?";
                request = null;
                restoreDraft(text);
            });
        return true;
    }

    function stop() {
        if (!request)
            return;
        request.abort();
        request = null;
        var last = chat.count - 1;
        if (last >= 0 && chat.get(last).who === "assistant" && !chat.get(last).body)
            chat.remove(last);  // stopped before any output
    }

    function reset() {
        stop();
        chat.clear();
        note = "";
    }

    fullRepresentation: PlasmaExtras.Representation {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 26
        Layout.preferredHeight: Kirigami.Units.gridUnit * 32
        Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        Layout.minimumHeight: Kirigami.Units.gridUnit * 18
        collapseMarginsHint: true

        header: PlasmaExtras.PlasmoidHeading {
            RowLayout {
                anchors.fill: parent
                Kirigami.Heading {
                    level: 3
                    text: "Ollama Chat"
                    Layout.fillWidth: true
                }
                PC3.Label {
                    text: root.modelName || "auto"
                    opacity: 0.6
                }
                PC3.ToolButton {
                    icon.name: "edit-clear-history"
                    text: "New chat"
                    display: QQC2.AbstractButton.IconOnly
                    enabled: chat.count > 0
                    onClicked: root.reset()
                    PC3.ToolTip.text: text
                    PC3.ToolTip.visible: hovered
                }
            }
        }

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            PC3.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: list
                    model: chat
                    spacing: Kirigami.Units.largeSpacing
                    clip: true
                    // ponytail: always follows the newest text; add "don't scroll while reading" if it annoys
                    onContentHeightChanged: positionViewAtEnd()

                    delegate: ColumnLayout {
                        required property string who
                        required property string body
                        width: ListView.view.width
                        spacing: 0

                        PC3.Label {
                            text: who === "user" ? "You" : "AI"
                            font.bold: true
                            color: who === "user" ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                        }
                        TextEdit {
                            Layout.fillWidth: true
                            text: body || "…"
                            // user text stays literal so pasted code isn't mangled by Markdown
                            textFormat: who === "user" ? TextEdit.PlainText : TextEdit.MarkdownText
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            color: Kirigami.Theme.textColor
                            selectionColor: Kirigami.Theme.highlightColor
                            selectedTextColor: Kirigami.Theme.highlightedTextColor
                            onLinkActivated: link => Qt.openUrlExternally(link)
                        }
                    }

                    PlasmaExtras.PlaceholderMessage {
                        anchors.centerIn: parent
                        width: parent.width - Kirigami.Units.gridUnit * 4
                        visible: list.count === 0
                        iconName: "dialog-messages"
                        text: "Ask anything"
                        explanation: "Paste text with Ctrl+V to ask about it"
                    }
                }
            }

            PC3.Label {
                Layout.fillWidth: true
                visible: root.note !== ""
                text: root.note
                color: Kirigami.Theme.negativeTextColor
                wrapMode: Text.Wrap
            }

            RowLayout {
                PC3.ScrollView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(input.implicitHeight, Kirigami.Units.gridUnit * 6)

                    PC3.TextArea {
                        id: input
                        placeholderText: "Message…  (Enter sends · Shift+Enter new line)"
                        wrapMode: TextEdit.Wrap
                        Keys.onReturnPressed: event => submit(event)
                        Keys.onEnterPressed: event => submit(event)

                        function submit(event) {
                            if (event.modifiers & Qt.ShiftModifier) {
                                event.accepted = false;  // newline
                                return;
                            }
                            event.accepted = true;  // Enter never stops a reply; only the button does
                            if (root.send(text))
                                text = "";
                        }
                    }
                }
                PC3.Button {
                    icon.name: root.request ? "media-playback-stop" : "document-send"
                    text: root.request ? "Stop" : "Send"
                    onClicked: {
                        if (root.request)
                            root.stop();
                        else if (root.send(input.text))
                            input.text = "";
                    }
                }
            }

            Connections {
                target: root
                function onExpandedChanged() {
                    if (root.expanded)
                        input.forceActiveFocus();
                }
                function onRestoreDraft(text) {
                    input.text = text;
                }
            }
        }
    }
}
