import { erstellePdf } from "./pdf.js";

// Start Elm app
const app = Elm.Main.init({
    node: document.getElementById("elm")
});

// Get current month and year
app.ports.getMonthandYear.subscribe(function () {
    const now = new Date();

    const month = now.toLocaleString('de-DE', {
        month: 'long'
    });

    const year = now.getFullYear().toString();

    app.ports.receiveMonthandYear.send({
        month: month,
        year: year
    });
});

// Sanft zu einem bereits aufgeklappten Formularabschnitt scrollen und ihn fokussieren.
app.ports.scrollToElement.subscribe(function (elementId) {
    requestAnimationFrame(function () {
        const element = document.getElementById(elementId);
        if (!element) return;

        const prefersReducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
        element.scrollIntoView({
            behavior: prefersReducedMotion ? "auto" : "smooth",
            block: "center"
        });

        if (typeof element.focus === "function") {
            element.focus({ preventScroll: true });
        }
    });
});

function getFileExtension(fileName) {
    const match = String(fileName || "").match(/\.([^.]+)$/);
    return match ? `.${match[1]}` : "";
}

function getFileDescription(mimeType) {
    if (mimeType === "application/pdf") return "PDF-Datei";
    if (mimeType === "application/json") return "JSON-Datei";
    if (mimeType === "image/png") return "PNG-Bild";
    if (mimeType === "text/plain") return "Textdatei";
    return "Datei";
}

async function requestSaveFileHandle(fileName, mimeType) {
    if (!window.showSaveFilePicker) {
        return undefined;
    }

    const extension = getFileExtension(fileName);

    try {
        return await window.showSaveFilePicker({
            suggestedName: fileName || "download",
            types: [
                {
                    description: getFileDescription(mimeType),
                    accept: {
                        [mimeType]: extension ? [extension] : [],
                    },
                },
            ],
        });
    } catch (error) {
        if (error.name === "AbortError") {
            return null;
        }

        console.warn("Save dialog is not available, falling back to browser download:", error);
        return undefined;
    }
}

async function saveBlob(blob, fileName, mimeType, fileHandle, options = {}) {
    if (fileHandle) {
        const writable = await fileHandle.createWritable();
        await writable.write(blob);
        await writable.close();
        return;
    }

    const url = URL.createObjectURL(blob);

    if (mimeType === "application/pdf" && options.openInNewTab) {
        const previewWindow = options.previewWindow;

        if (previewWindow && !previewWindow.closed) {
            previewWindow.location.href = url;
            setTimeout(() => URL.revokeObjectURL(url), 60000);
            return;
        }

        const openedWindow = window.open(url, "_blank");
        if (openedWindow) {
            setTimeout(() => URL.revokeObjectURL(url), 60000);
            return;
        }

        if (options.openInCurrentTabOnPopupBlock) {
            window.location.href = url;
            setTimeout(() => URL.revokeObjectURL(url), 60000);
            return;
        }
    }

    const a = document.createElement("a");
    a.href = url;
    a.download = fileName || "download";
    a.style.display = "none";

    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
}

// Generate PDF (Inhalt und Layout in pdf.js)
app.ports.generatePdf.subscribe(async (data) => {
    const pdfFileName = "ausgleichsanspruch.pdf";
    const pdfMimeType = "application/pdf";
    const saveHandle = await requestSaveFileHandle(pdfFileName, pdfMimeType);

    if (saveHandle === null) {
        return;
    }

    const shouldOpenPdfInNewTab = saveHandle === undefined;
    const pdfPreviewWindow = shouldOpenPdfInNewTab ? window.open("", "_blank") : undefined;

    if (pdfPreviewWindow) {
        pdfPreviewWindow.document.title = pdfFileName;
        pdfPreviewWindow.document.body.textContent = "PDF wird erstellt ...";
    }

    try {
        let logoBytes = null;
        try {
            const res = await fetch("assets/JTCLogo.png");
            logoBytes = res.ok ? await res.arrayBuffer() : null;
        } catch (fehler) {
            console.warn("Logo für das PDF nicht geladen:", fehler);
        }

        const pdfBytes = await erstellePdf(data, { logoBytes });
        const blob = new Blob([pdfBytes], { type: pdfMimeType });
        await saveBlob(blob, pdfFileName, pdfMimeType, saveHandle, {
            openInNewTab: shouldOpenPdfInNewTab,
            previewWindow: pdfPreviewWindow,
        });
    } catch (fehler) {
        console.error("PDF konnte nicht erstellt werden:", fehler);
        if (pdfPreviewWindow && !pdfPreviewWindow.closed) {
            pdfPreviewWindow.document.body.textContent = "Das PDF konnte nicht erstellt werden. Bitte versuchen Sie es erneut.";
        } else {
            window.alert("Das PDF konnte nicht erstellt werden. Bitte versuchen Sie es erneut.");
        }
    }
});

// Rechenweg: Kürzel-Link springt zur Zeile, in der die Zahl entsteht, und hebt sie kurz hervor
// (Vater teal, Mutter orange, allgemeine Werte grau).
document.addEventListener("click", function (e) {
    const ref = e.target.closest && e.target.closest("a[data-ref]");
    if (!ref) return;
    e.preventDefault();
    const ziel = document.getElementById(ref.getAttribute("href").slice(1));
    const box = ziel && ziel.closest("tr, .rw-formel, .rw-teil");
    if (!box) return;
    const ruhig = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    box.scrollIntoView({ behavior: ruhig ? "auto" : "smooth", block: "center" });
    box.style.setProperty("--rw-hl", ref.classList.contains("kv") ? "var(--asgla-vater)" : ref.classList.contains("km") ? "var(--asgla-mutter)" : "#9aa3ad");
    document.querySelectorAll(".rw-blink").forEach((alt) => alt.classList.remove("rw-blink"));
    void box.offsetWidth; // Animation neu starten, auch beim zweiten Klick auf dasselbe Ziel
    box.classList.add("rw-blink");
});


// Get URL from QR Code
app.ports.sendImageForQRDecode.subscribe(function (imageDataUrl) {

    decodeQRCodefromImage(imageDataUrl);
    //console.log("image data url received for QR decode:", imageDataUrl);
});

// Decode QR code from image URL
function decodeQRCodefromImage(imageUrl) {

    // Create temporary container for HTML5-QRCode
    const tempContainer = document.createElement('div');
    tempContainer.id = 'qr-reader';
    tempContainer.style.display = 'none';  // Hide the element
    document.body.appendChild(tempContainer);

    const html5QrCode = new Html5Qrcode("qr-reader", {
        formatsToSupport: [Html5QrcodeSupportedFormats.QR_CODE],
        experimentalFeatures: {
            useBarCodeDetectorIfSupported: true
        }
    });
    const image = new Image();
    image.onload = async function () {
        try {
            const canvas = document.createElement("canvas");
            const minSize = 400;
            const scale = Math.max(1, minSize / Math.min(image.width, image.height));
            canvas.width = image.width * scale;
            canvas.height = image.height * scale;

            const ctx = canvas.getContext("2d");
            // Disable image smoothing for better QR detection
            ctx.imageSmoothingEnabled = false;
            ctx.drawImage(image, 0, 0, canvas.width, canvas.height);


            canvas.toBlob(async (blob) => {
                const file = new File([blob], "qr-image.png", { type: "image/png" });

                try {
                    const result = await html5QrCode.scanFile(file, /* showImage */ false);
                    //console.log("QR Code found!");
                    //console.log("Raw Decoded Text:", result);

                    try {
                        const jsonData = JSON.parse(result);
                        //console.log("Valid JSON found:", jsonData);
                        app.ports.qrDecoded.send(result);
                    } catch (jsonError) {
                        //console.error("JSON parse error:", jsonError);
                        app.ports.qrError.send("Invalid QR code format");
                    }
                } catch (qrError) {
                    //console.warn("QR scan failed:", qrError);
                    app.ports.qrError.send("Could not read QR code");
                } finally {
                    // Cleanup
                    canvas.remove();
                    html5QrCode.clear();
                    tempContainer.remove();  // Remove temporary container
                }
            }, 'image/png');

        } catch (error) {
            //console.error('Processing error:', error);
            app.ports.qrError.send("Error processing image: " + error.message);
            html5QrCode.clear();
            tempContainer.remove();  // Remove temporary container
        }
    };

    image.onerror = function () {
        //console.error('Error loading image:', imageUrl);
        app.ports.qrError.send("Failed to load image");
        html5QrCode.clear();
        tempContainer.remove();  // Remove temporary container
    };

    image.src = imageUrl;
    //console.log("Decoding QR code from image:", imageUrl);
}

let html5QrCode = null;
let isScanning = false;

app.ports.startCameraScanner.subscribe(function () {
    startQRCameraScanner();
});

app.ports.stopCameraScanner.subscribe(function () {
    stopQRCameraScanner();
});

function waitForElementById(id, timeoutMs = 1500) {
    const startedAt = Date.now();

    return new Promise((resolve, reject) => {
        const check = () => {
            const element = document.getElementById(id);
            if (element) {
                resolve(element);
                return;
            }

            if (Date.now() - startedAt > timeoutMs) {
                reject(new Error(`Element #${id} not found`));
                return;
            }

            requestAnimationFrame(check);
        };

        check();
    });
}

function cleanupQRCameraScanner() {
    isScanning = false;

    if (html5QrCode) {
        try {
            html5QrCode.clear();
        } catch (clearError) {
            //console.error("Error clearing Html5Qrcode:", clearError);
        }

        html5QrCode = null;
    }
}

function withTimeout(promise, timeoutMs, message) {
    return Promise.race([
        promise,
        new Promise((_, reject) => {
            setTimeout(() => reject(new Error(message)), timeoutMs);
        })
    ]);
}

function ensureScannerVideoVisible() {
    const video = document.querySelector("#qr-camera-reader video");
    if (!video) {
        //console.warn("QR scanner started, but no video element was found.");
        return;
    }

    video.setAttribute("playsinline", "true");
    video.setAttribute("webkit-playsinline", "true");
    video.muted = true;
    video.style.display = "block";
    video.style.width = "100%";
    video.style.height = "auto";
    video.style.maxHeight = "70vh";
    video.style.objectFit = "cover";

    const playPromise = video.play();
    if (playPromise && typeof playPromise.catch === "function") {
        playPromise.catch((error) => {
            //console.warn("Camera video play() failed:", error);
        });
    }
}

// Start QR code scanner
async function startQRCameraScanner() {
    if (html5QrCode !== null && isScanning) {
        //console.log("Scanner already initialized");
        return;
    }

    cleanupQRCameraScanner();

    if (!window.isSecureContext) {
        app.ports.qrError.send("Kamera-Zugriff ist nur über HTTPS oder localhost möglich.");
        app.ports.cameraScannerStarted.send(false);
        return;
    }

    if (typeof Html5Qrcode === "undefined" || typeof Html5QrcodeSupportedFormats === "undefined") {
        app.ports.qrError.send("QR-Scanner konnte nicht geladen werden.");
        app.ports.cameraScannerStarted.send(false);
        return;
    }

    try {
        await waitForElementById('qr-camera-reader');
    } catch (error) {
        app.ports.qrError.send("Camera container not found");
        app.ports.cameraScannerStarted.send(false);
        return;
    }

    html5QrCode = new Html5Qrcode("qr-camera-reader", {
        formatsToSupport: [Html5QrcodeSupportedFormats.QR_CODE],
    });

    const config = {
        fps: 10,
        qrbox: function (viewfinderWidth, viewfinderHeight) {
            const minEdge = Math.min(viewfinderWidth, viewfinderHeight);
            const qrboxSize = Math.floor(Math.min(280, minEdge * 0.72));
            return { width: qrboxSize, height: qrboxSize };
        },
        aspectRatio: 1.333
    };

    const cameraStartSources = [
        { facingMode: "environment" },
        { facingMode: "user" },
        {}
    ];

    await tryNextConstraint(0);

    async function tryNextConstraint(index) {
        if (index >= cameraStartSources.length) {
            cleanupQRCameraScanner();
            app.ports.qrError.send("Kamera konnte nicht gestartet werden. Bitte Berechtigung prüfen und sicherstellen, dass die Seite über HTTPS geöffnet ist.");
            app.ports.cameraScannerStarted.send(false);
            return;
        }

        const cameraSource = cameraStartSources[index];
        //console.log("Trying camera source:", cameraSource);

        try {
            await withTimeout(
                html5QrCode.start(
                    cameraSource,
                    config,
                    function (decodedText) {
                        if (!isScanning) {
                            return;
                        }

                        //console.log("Raw QR content:", decodedText);

                        try {
                            const jsonData = JSON.parse(decodedText);
                            //console.log("Valid JSON found:", jsonData);

                            app.ports.qrDecoded.send(decodedText);

                            setTimeout(() => {
                                stopQRCameraScanner();
                            }, 100);
                        } catch (jsonError) {
                            //console.error("JSON parse error:", jsonError);
                            //console.log("Invalid QR content (not JSON):", decodedText);
                            app.ports.qrError.send("Invalid QR code format - expecting JSON");
                        }
                    },
                    function () {
                        // Decode misses are expected while the camera is open.
                    }
                ),
                20000,
                "Camera start timed out"
            );

            isScanning = true;
            ensureScannerVideoVisible();
            //console.log("QR Camera scanner started successfully with source:", cameraSource);
            app.ports.cameraScannerStarted.send(true);
        } catch (err) {
            //console.error("Camera start failed with source:", cameraSource, "Error:", err);
            cleanupQRCameraScanner();

            if (index + 1 < cameraStartSources.length) {
                html5QrCode = new Html5Qrcode("qr-camera-reader", {
                    formatsToSupport: [Html5QrcodeSupportedFormats.QR_CODE],
                });
                await tryNextConstraint(index + 1);
            } else {
                app.ports.qrError.send("Kamera konnte nicht gestartet werden. Bitte Berechtigung prüfen und sicherstellen, dass die Seite über HTTPS geöffnet ist.");
                app.ports.cameraScannerStarted.send(false);
            }
        }
    }
}

// Stop QR code scanner
function stopQRCameraScanner() {
    if (html5QrCode && isScanning) {
        html5QrCode.stop()
            .then(() => {
                //console.log("QR Camera scanner stopped");
                app.ports.cameraScannerStarted.send(false);
                cleanupQRCameraScanner();
            })
            .catch(err => {
                //console.error("Error stopping camera:", err);
                app.ports.cameraScannerStarted.send(false);
                cleanupQRCameraScanner();
            });
    } else {
        cleanupQRCameraScanner();
        app.ports.cameraScannerStarted.send(false);
    }
}

// Copy to clipboard
app.ports.copyToClipboard.subscribe(function (text) {
    navigator.clipboard.writeText(text).then(function () {
        //console.log("Copied to clipboard");
    }).catch(function (err) {
        //console.error("Could not copy text: ", err);
    });
});

// Open a static PDF as a temporary Blob URL in the browser PDF viewer.
async function openPdfInTab(pdfPath) {
    const previewWindow = window.open("", "_blank");

    if (previewWindow) {
        previewWindow.document.title = "Skript/Anleitung";
        previewWindow.document.body.textContent = "PDF wird geladen ...";
    }

    try {
        const response = await fetch(pdfPath);
        if (!response.ok) {
            throw new Error(`PDF konnte nicht geladen werden (${response.status}).`);
        }

        const pdfData = await response.arrayBuffer();
        const pdfBlob = new Blob([pdfData], { type: "application/pdf" });
        await saveBlob(
            pdfBlob,
            "Skript_ASGLA.pdf",
            "application/pdf",
            undefined,
            {
                openInNewTab: true,
                previewWindow,
                openInCurrentTabOnPopupBlock: true,
            }
        );
    } catch (error) {
        if (previewWindow && !previewWindow.closed) {
            previewWindow.close();
        }
        //console.error("Error opening PDF:", error);
    }
}

// Skript als Slider von rechts (Markdown aus skript.md, gerendert mit marked).
(function () {
    var panel = null;
    var isOpening = false;
    var lastFocus = null;

    function loadMarked() {
        if (window.marked) return Promise.resolve();
        return new Promise(function (resolve, reject) {
            var s = document.createElement("script");
            s.src = "vendor/marked.min.js";
            s.onload = resolve;
            s.onerror = reject;
            document.head.appendChild(s);
        });
    }

    var WIDTH_KEY = "asgla-skript-breite";

    function slug(text) {
        return text.toLowerCase().replace(/ä/g, "ae").replace(/ö/g, "oe").replace(/ü/g, "ue").replace(/ß/g, "ss")
            .replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
    }

    function scrollToAnchor(id) {
        if (!panel) return;
        var el = panel.querySelector("#skript-" + id);
        if (el) {
            el.scrollIntoView({ behavior: "smooth", block: "start" });
            el.classList.add("skript-flash");
            setTimeout(function () { el.classList.remove("skript-flash"); }, 1800);
        }
    }

    function buildToc(body, nav) {
        var list = document.createElement("ul");
        var links = [];
        var seen = {};
        var heads = body.querySelectorAll("h2, h3, h4");
        heads.forEach(function (h) {
            var id = slug(h.textContent);
            if (seen[id]) { seen[id] += 1; id = id + "-" + seen[id]; } else { seen[id] = 1; }
            h.id = "skript-" + id;
            if (h.tagName === "H4") return; // nur Anker, nicht im Inhaltsverzeichnis
            var li = document.createElement("li");
            li.className = h.tagName === "H3" ? "skript-toc-sub" : "";
            var a = document.createElement("a");
            a.href = "#" + h.id;
            a.textContent = h.textContent;
            a.addEventListener("click", function (e) {
                e.preventDefault();
                var det = a.closest("details");
                if (det) det.removeAttribute("open");
                h.scrollIntoView({ behavior: "smooth", block: "start" });
            });
            li.appendChild(a);
            list.appendChild(li);
            links.push({ head: h, link: a });
        });
        nav.appendChild(list);

        // Scrollspy: aktuelle Überschrift im Inhaltsverzeichnis markieren
        function update() {
            var top = body.getBoundingClientRect().top + 24;
            var current = links[0];
            links.forEach(function (l) { if (l.head.getBoundingClientRect().top <= top) current = l; });
            links.forEach(function (l) {
                var active = l === current;
                l.link.classList.toggle("is-active", active);
                if (active) l.link.setAttribute("aria-current", "location"); else l.link.removeAttribute("aria-current");
            });
            var summary = panel && panel.querySelector(".skript-toc-aktuell");
            if (summary && current) summary.textContent = current.link.textContent;
        }
        body.addEventListener("scroll", update, { passive: true });
        update();
    }

    function setupResize(handle, aside) {
        var saved = null;
        try { saved = parseInt(localStorage.getItem(WIDTH_KEY), 10); } catch (e) {}
        if (saved) aside.style.width = Math.min(Math.max(saved, 320), window.innerWidth * 0.95) + "px";
        function move(e) {
            var w = Math.min(Math.max(window.innerWidth - e.clientX, 320), window.innerWidth * 0.95);
            aside.style.width = w + "px";
        }
        function stop(e) {
            handle.releasePointerCapture(e.pointerId);
            handle.removeEventListener("pointermove", move);
            handle.removeEventListener("pointerup", stop);
            aside.classList.remove("is-resizing");
            try { localStorage.setItem(WIDTH_KEY, String(parseInt(aside.style.width, 10))); } catch (err) {}
        }
        handle.addEventListener("pointerdown", function (e) {
            e.preventDefault();
            handle.setPointerCapture(e.pointerId);
            aside.classList.add("is-resizing");
            handle.addEventListener("pointermove", move);
            handle.addEventListener("pointerup", stop);
        });
        handle.addEventListener("keydown", function (e) {
            var cur = aside.getBoundingClientRect().width, step = 40;
            if (e.key === "ArrowLeft") { aside.style.width = Math.min(cur + step, window.innerWidth * 0.95) + "px"; e.preventDefault(); }
            if (e.key === "ArrowRight") { aside.style.width = Math.max(cur - step, 320) + "px"; e.preventDefault(); }
        });
    }

    function close() {
        if (!panel) return;
        panel.classList.remove("is-open");
        document.removeEventListener("keydown", onKey, true);
        var p = panel;
        panel = null;
        setTimeout(function () { p.remove(); }, 250);
        if (lastFocus && lastFocus.focus) lastFocus.focus();
    }

    function onKey(e) {
        if (!panel) return;
        if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); close(); return; }
        if (e.key === "Tab") {
            var f = panel.querySelectorAll("a[href], button, summary, [tabindex]:not([tabindex='-1'])");
            if (!f.length) return;
            var first = f[0], last = f[f.length - 1];
            if (e.shiftKey && document.activeElement === first) { e.preventDefault(); last.focus(); }
            else if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first.focus(); }
            else if (!panel.contains(document.activeElement)) { e.preventDefault(); first.focus(); }
        }
    }

    async function open(pdfPath, anchor) {
        if (panel) { if (anchor) scrollToAnchor(anchor); return; }
        if (isOpening) return;
        isOpening = true;
        lastFocus = document.activeElement;
        try {
            var res = await fetch("skript.md");
            if (!res.ok) throw new Error("skript.md " + res.status);
            var md = await res.text();
            await loadMarked();
            panel = document.createElement("div");
            panel.className = "skript-overlay";
            panel.innerHTML =
                '<div class="skript-backdrop"></div>' +
                '<aside class="skript-panel" role="dialog" aria-modal="true" aria-labelledby="skript-titel">' +
                '<div class="skript-resize" role="separator" aria-orientation="vertical" aria-label="Breite der Seitenleiste ändern (Pfeiltasten links/rechts)" tabindex="0" title="Zum Vergrößern nach links ziehen"></div>' +
                '<header class="skript-head"><h2 id="skript-titel">Skript/Anleitung</h2>' +
                '<a class="skript-pdf" href="' + pdfPath + '" download><i class="fas fa-download" aria-hidden="true"></i> PDF herunterladen</a>' +
                '<button type="button" class="skript-close" aria-label="Skript schließen">&times;</button></header>' +
                '<details class="skript-toc"><summary>Inhaltsverzeichnis<span class="skript-toc-aktuell"></span></summary><nav aria-label="Inhaltsverzeichnis"></nav></details>' +
                '<div class="skript-body content"></div></aside>';
            var body = panel.querySelector(".skript-body");
            body.innerHTML = window.marked.parse(md);
            body.querySelectorAll("a[href^='http']").forEach(function (a) { a.target = "_blank"; a.rel = "noopener noreferrer"; });
            buildToc(body, panel.querySelector(".skript-toc nav"));
            panel.querySelector(".skript-backdrop").addEventListener("click", close);
            panel.querySelector(".skript-close").addEventListener("click", close);
            document.body.appendChild(panel);
            setupResize(panel.querySelector(".skript-resize"), panel.querySelector(".skript-panel"));
            document.addEventListener("keydown", onKey, true);
            requestAnimationFrame(function () {
                panel.classList.add("is-open");
                panel.querySelector(".skript-close").focus();
                if (anchor) setTimeout(function () { scrollToAnchor(anchor); }, 300);
            });
        } catch (error) {
            panel = null;
            openPdfInTab(pdfPath);
        } finally {
            isOpening = false;
        }
    }

    app.ports.openPdfBlob.subscribe(function (pdfPath) { open(pdfPath); });

    // Begriffe im Rechner können das Skript an einer Stelle öffnen: <a data-skript="sockelbetrag">
    document.addEventListener("click", function (e) {
        var t = e.target.closest && e.target.closest("[data-skript]");
        if (!t) return;
        e.preventDefault();
        open("Skript_ASGLA.pdf", t.getAttribute("data-skript"));
    });
})();

// Escape schließt das Zwischenspeichern-Fenster (ohne den Skript-Slider zu stören)
document.addEventListener("keydown", function (e) {
    if (e.key !== "Escape" || document.querySelector(".skript-overlay")) return;
    var modal = document.querySelector(".modal.is-active");
    if (!modal) return;
    var closeBtn = modal.querySelector(".delete, .modal-close, [aria-label*='chließen']");
    if (closeBtn) { e.preventDefault(); closeBtn.click(); }
});

// Download file handler
app.ports.downloadFile.subscribe(async function (file) {
    var blob;

    if (file.mimeType === "image/png") {
        if (!file.content) {
            //console.error("PNG content is empty");
            return;
        }

        try {
            // Remove data URL prefix if present (e.g., "data:image/png;base64,")
            var base64Data = file.content.replace(/^data:image\/png;base64,/, '');

            var binary = atob(base64Data); // decode base64
            var array = new Uint8Array(binary.length);
            for (var i = 0; i < binary.length; i++) {
                array[i] = binary.charCodeAt(i);
            }
            blob = new Blob([array], { type: file.mimeType });
        } catch (error) {
            //console.error("Error processing PNG data:", error);
            return;
        }
    } else if (file.mimeType === "text/plain" || file.mimeType === "application/json") {
        // Handle text files (including JSON)
        if (!file.content && file.content !== "") {
            //console.error("Text content is empty");
            return;
        }
        blob = new Blob([file.content], { type: file.mimeType });
    } else {
        //console.error("Unsupported file type:", file.mimeType);
        return;
    }

    const saveHandle = await requestSaveFileHandle(file.name || "download", file.mimeType);
    if (saveHandle === null) {
        return;
    }

    try {
        await saveBlob(blob, file.name || "download", file.mimeType, saveHandle);
    } catch (error) {
        //console.error("Error triggering download:", error);
    }
});


// Handle page unload to clean up camera resources
window.addEventListener('beforeunload', function () {
    if (isScanning) {
        //console.log("Page unloading, cleaning up QR scanner");
        stopQRCameraScanner();
    }
});

// Darstellung: Nach „Berechnen“ bzw. bei einer Fehlermeldung zur Ergebniskarte oder Meldung scrollen.
// Elm (Browser.document) rendert in document.body, daher wird dort beobachtet.
(() => {
    const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const ziele = ".ergebnis-karte, .form-error";

    new MutationObserver((eintraege) => {
        for (const eintrag of eintraege) {
            for (const knoten of eintrag.addedNodes) {
                if (!(knoten instanceof Element)) continue;
                const ziel = knoten.matches(ziele) ? knoten : knoten.querySelector(ziele);
                if (ziel) {
                    ziel.scrollIntoView({ behavior: reduceMotion ? "auto" : "smooth", block: "start" });
                    return;
                }
            }
        }
    }).observe(document.body, { childList: true, subtree: true });
})();
