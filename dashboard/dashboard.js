let policyChart = null;
let latencyChart = null;

async function loadMetrics() {
  try {
    const response = await fetch("data/metrics.json");
    const data = await response.json();

    updateSummaryCards(data.summary);
    updateCharts(data);
    updateTestResultsTable(data.test_results);
    updatePoliciesList(data.policies);
    updateLastUpdated(data.summary.timestamp);
  } catch (error) {
    console.error("Error loading metrics:", error);
    alert(
      "Failed to load metrics. Make sure metrics.json exists in the data folder."
    );
  }
}

function updateSummaryCards(summary) {
  document.getElementById("totalTests").textContent = summary.total_tests;
  document.getElementById(
    "successRate"
  ).textContent = `${summary.success_rate}%`;
  document.getElementById(
    "avgLatency"
  ).textContent = `${summary.avg_latency_ms}ms`;
  document.getElementById("unauthorizedAttempts").textContent =
    summary.unauthorized_attempts;
}

function updateCharts(data) {
  // Policy Decisions Pie Chart
  const policyCtx = document.getElementById("policyChart").getContext("2d");

  if (policyChart) {
    policyChart.destroy();
  }

  policyChart = new Chart(policyCtx, {
    type: "pie",
    data: {
      labels: ["Allowed", "Blocked"],
      datasets: [
        {
          data: [data.summary.total_allowed, data.summary.total_blocked],
          backgroundColor: ["#28a745", "#dc3545"],
          borderWidth: 2,
          borderColor: "#fff",
        },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: true,
      plugins: {
        legend: {
          position: "bottom",
        },
      },
    },
  });

  // Latency Bar Chart
  const latencyCtx = document.getElementById("latencyChart").getContext("2d");

  if (latencyChart) {
    latencyChart.destroy();
  }

  const testNames = data.test_results.map((t) =>
    t.name.split("_").slice(0, 2).join(" ")
  );
  const latencies = data.test_results.map((t) => t.latency_ms);

  latencyChart = new Chart(latencyCtx, {
    type: "bar",
    data: {
      labels: testNames,
      datasets: [
        {
          label: "Latency (ms)",
          data: latencies,
          backgroundColor: "#19297C",
          borderColor: "#120450",
          borderWidth: 1,
        },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: true,
      scales: {
        y: {
          beginAtZero: true,
          title: {
            display: true,
            text: "Milliseconds",
          },
        },
      },
      plugins: {
        legend: {
          display: false,
        },
      },
    },
  });
}

function updateTestResultsTable(results) {
  const tbody = document.querySelector("#testResults tbody");
  tbody.innerHTML = "";

  results.forEach((result) => {
    const row = document.createElement("tr");

    const badgeClass = result.passed
      ? "badge bg-success badge-pass"
      : "badge bg-danger badge-fail";
    const statusText = result.passed ? "✅ Pass" : "❌ Fail";
    const decisionClass =
      result.decision === "allowed" ? "decision-allowed" : "decision-blocked";

    row.innerHTML = `
            <td>${result.name}</td>
            <td>${result.source}</td>
            <td>${result.target}</td>
            <td>${result.expected}</td>
            <td class="${decisionClass}">${result.decision.toUpperCase()}</td>
            <td>${result.latency_ms}ms</td>
            <td><span class="${badgeClass}">${statusText}</span></td>
        `;

    tbody.appendChild(row);
  });
}

function updatePoliciesList(policies) {
  const container = document.getElementById("policiesList");
  container.innerHTML = "";

  policies.forEach((policy) => {
    const col = document.createElement("div");
    col.className = "col";
    col.innerHTML = `
            <div class="policy-item">
                <strong>${policy.name}</strong><br>
                <small class="text-muted">${policy.namespace}</small>
            </div>
        `;
    container.appendChild(col);
  });
}

function updateLastUpdated(timestamp) {
  const date = new Date(timestamp);
  document.getElementById("lastUpdated").textContent = date.toLocaleString();
}

// Load metrics on page load
document.addEventListener("DOMContentLoaded", loadMetrics);
