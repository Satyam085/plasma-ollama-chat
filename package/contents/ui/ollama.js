.pragma library

// Streams one chat reply from Ollama, calling onChunk(text) as tokens arrive, then onDone()
// or onError(message). Returns {abort()}: aborting closes the connection (Ollama stops
// generating) and suppresses every later callback.
function chat(url, model, messages, onChunk, onDone, onError) {
    var xhr = new XMLHttpRequest();
    var parsed = 0;       // chars of responseText already handled
    var stopped = false;
    var failure = "";

    xhr.onreadystatechange = function () {
        if (stopped)
            return;
        if (xhr.readyState >= XMLHttpRequest.LOADING && xhr.status === 200) {
            var text = xhr.responseText;
            var end = text.lastIndexOf("\n") + 1;  // only complete NDJSON lines
            if (end > parsed) {
                var lines = text.slice(parsed, end).split("\n");
                parsed = end;
                for (var i = 0; i < lines.length; i++) {
                    if (!lines[i])
                        continue;
                    var d = JSON.parse(lines[i]);
                    if (d.error)
                        failure = d.error;
                    else if (d.message && d.message.content)
                        onChunk(d.message.content);
                }
            }
        }
        if (xhr.readyState === XMLHttpRequest.DONE) {
            if (xhr.status === 0)
                onError("can't connect");
            else if (xhr.status !== 200)
                onError("HTTP " + xhr.status + " " + xhr.responseText.slice(0, 200));
            else if (failure)
                onError(failure);
            else
                onDone();
        }
    };
    xhr.open("POST", url);
    xhr.setRequestHeader("Content-Type", "application/json");
    xhr.send(JSON.stringify({ model: model, messages: messages, stream: true }));
    return { abort: function () { stopped = true; xhr.abort(); } };
}

// Calls cb(names) with the models Ollama has installed, or [] if it can't be reached.
function models(serverUrl, cb) {
    var xhr = new XMLHttpRequest();
    xhr.onreadystatechange = function () {
        if (xhr.readyState !== XMLHttpRequest.DONE)
            return;
        try {
            cb(JSON.parse(xhr.responseText).models.map(function (m) { return m.name; }));
        } catch (e) {
            cb([]);
        }
    };
    xhr.open("GET", serverUrl + "/api/tags");
    xhr.send();
}
