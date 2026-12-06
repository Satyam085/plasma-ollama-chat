import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "ollama.js" as Ollama

KCM.SimpleKCM {
    id: page

    property string cfg_serverUrl
    property string cfg_model
    // Plasma sets these too; declared so it doesn't warn about unknown properties
    property string cfg_serverUrlDefault
    property string cfg_modelDefault

    property var installed: []
    property bool loaded: false

    function refresh() {
        loaded = false;
        Ollama.models(cfg_serverUrl.replace(/\/+$/, ""), function (names) {
            installed = names;
            loaded = true;
        });
    }

    Component.onCompleted: refresh()

    Kirigami.FormLayout {
        QQC2.TextField {
            Kirigami.FormData.label: "Ollama server:"
            text: page.cfg_serverUrl
            placeholderText: "http://localhost:11434"
            onTextEdited: page.cfg_serverUrl = text
            onEditingFinished: page.refresh()
        }

        QQC2.ComboBox {
            id: modelBox
            Kirigami.FormData.label: "Model:"
            textRole: "text"
            valueRole: "value"
            model: {
                var names = page.installed.slice();
                if (page.cfg_model && names.indexOf(page.cfg_model) < 0)
                    names.unshift(page.cfg_model);  // keep a saved model even if Ollama is down
                return [{ text: "Automatic (first installed model)", value: "" }]
                    .concat(names.map(n => ({ text: n, value: n })));
            }
            onModelChanged: Qt.callLater(() => currentIndex = indexOfValue(page.cfg_model))
            onActivated: page.cfg_model = currentValue
        }

        QQC2.Label {
            visible: page.loaded && page.installed.length === 0
            text: "No models found at this address. Is Ollama running?"
            color: Kirigami.Theme.negativeTextColor
        }

        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            text: "Tip: pick an instruct (non-thinking) model for quick replies; thinking models wait longer before the answer appears."
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }
    }
}
