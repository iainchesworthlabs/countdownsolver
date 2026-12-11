// SPDX-License-Identifier: GPL-3.0-or-later

// Starts the app in the page: downloads and unpacks the WebAssembly module, hands it to Qt's loader
// (qtloader.js), shows the loading message until the first frame, and says so when it cannot start or has
// stopped. A file of its own, so the page's content security policy can refuse inline script.

(function () {
    "use strict";

    const loading = document.getElementById("loading");
    const text = document.getElementById("loading-text");
    const screen = document.getElementById("screen");

    function fail(message) {
        loading.classList.add("failed");
        loading.style.display = "flex";
        screen.style.display = "none";
        text.textContent = message;
    }

    // The module is stored as a gzip file and unpacked here, because the host does not compress a file of this size
    // (docs/web.md).
    function loadModule() {
        return fetch("countdownsolver.wasm.gz").then(function (response) {
            if (!response.ok) {
                throw new Error("the app could not be downloaded (HTTP " + response.status + ")");
            }
            const unpacked = response.body.pipeThrough(new DecompressionStream("gzip"));
            return WebAssembly.compileStreaming(new Response(unpacked, { headers: { "Content-Type": "application/wasm" } }));
        });
    }

    if (typeof WebAssembly !== "object" || typeof DecompressionStream !== "function" || typeof qtLoad !== "function"
            || typeof window.countdownsolver_entry !== "function") {
        fail("This browser cannot run Countdown Solver. Try a recent version of Chrome, Edge, Firefox or Safari.");
        return;
    }

    qtLoad({
        qt: {
            entryFunction: window.countdownsolver_entry,
            module: loadModule(),
            containerElements: [screen],
            onLoaded: function () {
                loading.style.display = "none";
                screen.style.display = "block";
            },
            onExit: function () {
                fail("Countdown Solver has stopped. Reload the page to start again.");
            }
        }
    }).catch(function (error) {
        console.error(error);
        fail("Countdown Solver could not start. Reload the page to try again.");
    });
})();
