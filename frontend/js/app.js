
const API = "http://127.0.0.1:8000/api";

let measurementChart = null;

const $ = (id) => document.getElementById(id);

function showNumber(id, value) {
    $(id).textContent = value ?? 0;
}

function formatDate(value) {
    if (!value) return "-";

    const date = new Date(value);

    if (Number.isNaN(date.getTime())) return value;

    return date.toLocaleString("tr-TR");
}

function createCell(value) {
    const td = document.createElement("td");
    td.textContent = value ?? "-";
    return td;
}

function createBadge(value) {
    const td = document.createElement("td");
    const badge = document.createElement("span");

    badge.className = "status-badge";

    if (value === "Aktif" || value === "Açık") {
        badge.classList.add("active");
    } else if (value === "Bakımda" || value === "Yüksek") {
        badge.classList.add("warning");
    } else if (value === "Pasif" || value === "Çözüldü") {
        badge.classList.add("inactive");
    } else if (value === "Kritik") {
        badge.classList.add("alert");
    }

    badge.textContent = value ?? "-";
    td.appendChild(badge);

    return td;
}

function showConnection(isOnline) {
    const dot = $("connectionDot");
    const text = $("connectionText");

    dot.classList.toggle("offline", !isOnline);
    text.textContent = isOnline
        ? "Veritabanı bağlı"
        : "Bağlantı kurulamadı";
}

async function getData(endpoint) {
    const response = await fetch(`${API}${endpoint}`);

    if (!response.ok) {
        throw new Error(`API hatası: ${response.status}`);
    }

    return response.json();
}

async function loadHealth() {
    try {
        await getData("/health");
        showConnection(true);
    } catch (error) {
        showConnection(false);
        throw error;
    }
}

async function loadSummary() {
    const data = await getData("/dashboard/summary");

    showNumber("factoryCount", data.FabrikaSayisi);
    showNumber("machineCount", data.MakineSayisi);
    showNumber("sensorCount", data.SensorSayisi);
    showNumber("alertCount", data.AcikAlarmSayisi);

    $("acknowledgedCount").textContent =
        `Görüldü: ${data.GorulmusAlarmSayisi ?? 0}`;
}

async function loadMachines() {
    const machines = await getData("/dashboard/machines");
    const table = $("machinesTable");

    table.replaceChildren();

    if (!machines.length) {
        table.innerHTML =
            '<tr><td colspan="7">Makine kaydı bulunamadı.</td></tr>';
        renderMachineStatus([]);
        return;
    }

    machines.forEach(machine => {
        const tr = document.createElement("tr");

        tr.append(
            createCell(machine.MakineKodu),
            createCell(machine.MakineAdi),
            createCell(machine.FabrikaAdi),
            createCell(machine.HatAdi),
            createBadge(machine.MakineDurumu),
            createCell(machine.SensorSayisi),
            createCell(machine.AcikAlarmSayisi)
        );

        table.appendChild(tr);
    });

    renderMachineStatus(machines);
}

function renderMachineStatus(machines) {
    const container = $("machineStatusList");
    container.replaceChildren();

    const statuses = {
        "Aktif": { count: 0, color: "#32c995" },
        "Pasif": { count: 0, color: "#8291a9" },
        "Bakımda": { count: 0, color: "#f4bc67" }
    };

    machines.forEach(machine => {
        const status = machine.MakineDurumu;

        if (statuses[status]) {
            statuses[status].count++;
        }
    });

    Object.entries(statuses).forEach(([name, info]) => {
        const row = document.createElement("div");
        row.className = "status-row";

        const label = document.createElement("div");
        label.className = "status-label";

        const dot = document.createElement("span");
        dot.className = "status-color";
        dot.style.background = info.color;

        const text = document.createElement("span");
        text.textContent = name;

        label.append(dot, text);

        const count = document.createElement("strong");
        count.className = "status-count";
        count.textContent = info.count;

        row.append(label, count);
        container.appendChild(row);
    });
}

async function loadMeasurements() {
    const measurements = await getData("/dashboard/measurements");
    const table = $("measurementsTable");

    table.replaceChildren();

    if (!measurements.length) {
        table.innerHTML =
            '<tr><td colspan="4">Ölçüm kaydı bulunamadı.</td></tr>';
        renderMeasurementChart([]);
        return;
    }

    measurements.forEach(item => {
        const tr = document.createElement("tr");

        tr.append(
            createCell(item.SensorAdi),
            createCell(item.MakineAdi),
            createCell(
                item.Deger == null
                    ? "-"
                    : `${item.Deger} ${item.Birim ?? ""}`
            ),
            createCell(formatDate(item.OlcumZamani))
        );

        table.appendChild(tr);
    });

    renderMeasurementChart(measurements);
}

function renderMeasurementChart(measurements) {
    const canvas = $("measurementChart");

    if (measurementChart) {
        measurementChart.destroy();
    }

    measurementChart = new Chart(canvas, {
        type: "bar",
        data: {
            labels: measurements.map(item => item.SensorAdi),
            datasets: [{
                label: "Son ölçüm",
                data: measurements.map(item => Number(item.Deger)),
                backgroundColor: "rgba(139, 124, 255, 0.75)",
                borderColor: "#8b7cff",
                borderWidth: 1,
                borderRadius: 6
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            indexAxis: "y",
            plugins: {
                legend: {
                    labels: {
                        color: "#aab8cc"
                    }
                }
            },
            scales: {
                x: {
                    ticks: { color: "#8291a9" },
                    grid: { color: "#24334b" }
                },
                y: {
                    ticks: { color: "#aab8cc" },
                    grid: { display: false }
                }
            }
        }
    });
}

async function loadAlerts() {
    const alerts = await getData("/dashboard/alerts");
    const table = $("alertsTable");

    table.replaceChildren();

    if (!alerts.length) {
        table.innerHTML =
            '<tr><td colspan="3">Aktif alarm bulunmuyor.</td></tr>';
        return;
    }

    alerts.forEach(alert => {
        const tr = document.createElement("tr");

        tr.append(
            createCell(alert.MakineAdi),
            createBadge(alert.OnemDerecesi),
            createBadge(alert.Durum)
        );

        table.appendChild(tr);
    });
}

async function loadDashboard() {
    $("lastUpdated").textContent = "Veriler yükleniyor...";

    try {
        await loadHealth();

        const results = await Promise.allSettled([
            loadSummary(),
            loadMachines(),
            loadMeasurements(),
            loadAlerts()
        ]);

        const failed = results.filter(
            result => result.status === "rejected"
        );

        if (failed.length) {
            console.error("Yüklenemeyen bölümler:", failed);
            $("lastUpdated").textContent =
                "Bazı veriler yüklenemedi. Konsolu kontrol edin.";
        } else {
            $("lastUpdated").textContent =
                `Son güncelleme: ${new Date().toLocaleTimeString("tr-TR")}`;
        }

    } catch (error) {
        console.error(error);
        showConnection(false);

        $("lastUpdated").textContent =
            "API bağlantısı kurulamadı.";
    }
}

$("refreshButton").addEventListener("click", loadDashboard);

loadDashboard();

let historyChart = null;

async function loadSensors() {
    const select = $("sensorSelect");

    try {
        const sensors = await getData("/sensors/");

        select.replaceChildren();

        if (!sensors.length) {
            select.add(new Option("Sensör bulunamadı", ""));
            return;
        }

        sensors.forEach(sensor => {
            const option = new Option(
                `${sensor.SensorAdi} (${sensor.SensorKodu})`,
                sensor.SensorID
            );

            select.add(option);
        });

        await loadSensorHistory();

    } catch (error) {
        console.error("Sensör listesi yüklenemedi:", error);
        select.replaceChildren(
            new Option("Sensörler yüklenemedi", "")
        );
    }
}

async function loadSensorHistory() {
    const sensorId = $("sensorSelect").value;

    if (!sensorId) return;

    const button = $("filterButton");
    button.disabled = true;
    button.textContent = "Yükleniyor...";

    try {
        const params = new URLSearchParams();

        const start = $("startDate").value;
        const end = $("endDate").value;

        if (start) {
            params.set("start", start);
        }

        if (end) {
            params.set("end", end);
        }

        const queryString = params.toString();

        const endpoint =
            `/sensors/${sensorId}/measurements` +
            (queryString ? `?${queryString}` : "");

        const result = await getData(endpoint);

        $("sensorInfo").textContent =
            `${result.sensor.SensorAdi} • ` +
            `${result.sensor.SensorKodu} • ` +
            `${result.sensor.Birim ?? ""}`;

        $("historyCount").textContent =
            `Toplam ${result.count} ölçüm gösteriliyor.`;

        renderHistoryChart(
            result.measurements,
            result.sensor.Birim
        );

    } catch (error) {
        console.error("Sensör geçmişi yüklenemedi:", error);

        $("sensorInfo").textContent =
            "Ölçüm verileri yüklenirken hata oluştu.";

        $("historyCount").textContent = error.message;

        if (historyChart) {
            historyChart.destroy();
            historyChart = null;
        }

    } finally {
        button.disabled = false;
        button.textContent = "Ölçümleri Getir";
    }
}

function renderHistoryChart(measurements, unit) {
    const canvas = $("historyChart");

    if (historyChart) {
        historyChart.destroy();
    }

    historyChart = new Chart(canvas, {
        type: "line",

        data: {
            labels: measurements.map(item =>
                formatDate(item.OlcumZamani)
            ),

            datasets: [{
                label: `Sensör değeri (${unit ?? ""})`,
                data: measurements.map(item =>
                    item.Deger == null ? null : Number(item.Deger)
                ),
                borderColor: "#8b7cff",
                backgroundColor: "rgba(139, 124, 255, 0.12)",
                borderWidth: 2,
                pointRadius: measurements.length > 100 ? 0 : 3,
                pointHoverRadius: 5,
                tension: 0.25,
                fill: true,
                spanGaps: false
            }]
        },

        options: {
            responsive: true,
            maintainAspectRatio: false,

            interaction: {
                intersect: false,
                mode: "index"
            },

            plugins: {
                legend: {
                    labels: {
                        color: "#aab8cc"
                    }
                }
            },

            scales: {
                x: {
                    ticks: {
                        color: "#8291a9",
                        maxTicksLimit: 10,
                        maxRotation: 0
                    },
                    grid: {
                        color: "#24334b"
                    }
                },

                y: {
                    title: {
                        display: true,
                        text: unit ?? "Değer",
                        color: "#8291a9"
                    },
                    ticks: {
                        color: "#8291a9"
                    },
                    grid: {
                        color: "#24334b"
                    }
                }
            }
        }
    });
}

$("filterButton").addEventListener(
    "click",
    loadSensorHistory
);

$("sensorSelect").addEventListener(
    "change",
    loadSensorHistory
);

loadSensors();
