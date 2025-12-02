import subprocess
import yaml
import json
import time
from datetime import datetime
from typing import Optional, Tuple, Dict, List

def run_curl_from_pod(
    source_namespace: str,
    source_pod: str,
    url: str,
    timeout: int = 5,
) -> Tuple[Optional[str], Optional[str], float]:
    """Run curl and measure latency"""
    start_time = time.time()
    
    cmd = [
        "kubectl", "exec", "-n", source_namespace, source_pod, "--",
        "curl", "-s", "-o", "/dev/null", "-w", "%{http_code}",
        "--max-time", str(timeout),
        url
    ]

    result = subprocess.run(cmd, capture_output=True, text=True)
    latency = time.time() - start_time

    if result.returncode != 0:
        return None, result.stderr.strip() or result.stdout.strip(), latency

    return result.stdout.strip(), None, latency


def evaluate(expected: str, status_code: Optional[str], error: Optional[str]) -> str:
    """Evaluate test result and return decision"""
    if expected == "allow":
        if status_code is None:
            return "blocked"
        if status_code.startswith("2") or status_code.startswith("3"):
            return "allowed"
        return "blocked"
    
    if expected == "deny":
        if error is not None or status_code is None:
            return "blocked"
        if status_code.startswith("4") or status_code.startswith("5"):
            return "blocked"
        return "allowed"  # Should have been blocked but wasn't
    
    return "unknown"


def get_pod_info() -> Dict:
    """Get information about running pods and policies"""
    cmd = ["kubectl", "get", "pods", "-o", "json"]
    result = subprocess.run(cmd, capture_output=True, text=True)
    
    if result.returncode != 0:
        return {}
    
    return json.loads(result.stdout)


def get_network_policies() -> List[Dict]:
    """Get list of network policies"""
    cmd = ["kubectl", "get", "networkpolicies", "-o", "json"]
    result = subprocess.run(cmd, capture_output=True, text=True)
    
    if result.returncode != 0:
        return []
    
    data = json.loads(result.stdout)
    return data.get("items", [])


def run_monitoring_cycle(config_path="test_cases.yaml", output_path="../dashboard/data/metrics.json"):
    """Run one complete monitoring cycle and save results"""
    
    with open(config_path, "r") as f:
        cfg = yaml.safe_load(f)

    tests = cfg.get("tests", [])
    test_results = []
    
    # Counters for summary metrics
    total_allowed = 0
    total_blocked = 0
    unauthorized_attempts = 0
    latencies = []

    print(f"\n{'='*60}")
    print(f"Monitoring Cycle Started: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print(f"{'='*60}\n")

    for t in tests:
        name = t["name"]
        ns = t["source_namespace"]
        pod = t["source_pod"]
        url = t["target_url"]
        expected = t["expected"]

        print(f"Testing: {name}")
        print(f"  {pod} → {url}")

        status_code, error, latency = run_curl_from_pod(ns, pod, url)
        decision = evaluate(expected, status_code, error)
        
        passed = (decision == "allowed" and expected == "allow") or \
                 (decision == "blocked" and expected == "deny")
        
        # Update counters
        if decision == "allowed":
            total_allowed += 1
        elif decision == "blocked":
            total_blocked += 1
        
        if expected == "deny" and decision == "allowed":
            unauthorized_attempts += 1
        
        if latency:
            latencies.append(latency)

        result = {
            "name": name,
            "source": pod,
            "target": url,
            "expected": expected,
            "decision": decision,
            "status_code": status_code,
            "latency_ms": round(latency * 1000, 2),
            "timestamp": datetime.now().isoformat(),
            "passed": passed
        }
        
        test_results.append(result)
        
        status_icon = "✅" if passed else "❌"
        print(f"  Result: {decision.upper()} ({latency*1000:.0f}ms) {status_icon}\n")

    # Get pod and policy information
    pods_info = get_pod_info()
    policies = get_network_policies()
    
    # Calculate summary metrics
    total_tests = len(test_results)
    passed_tests = sum(1 for r in test_results if r["passed"])
    success_rate = (passed_tests / total_tests * 100) if total_tests > 0 else 0
    avg_latency = sum(latencies) / len(latencies) if latencies else 0

    summary = {
        "timestamp": datetime.now().isoformat(),
        "total_tests": total_tests,
        "passed_tests": passed_tests,
        "success_rate": round(success_rate, 2),
        "total_allowed": total_allowed,
        "total_blocked": total_blocked,
        "unauthorized_attempts": unauthorized_attempts,
        "avg_latency_ms": round(avg_latency * 1000, 2),
        "min_latency_ms": round(min(latencies) * 1000, 2) if latencies else 0,
        "max_latency_ms": round(max(latencies) * 1000, 2) if latencies else 0,
        "total_policies": len(policies),
        "total_pods": len(pods_info.get("items", []))
    }

    # Compile full report
    report = {
        "summary": summary,
        "test_results": test_results,
        "policies": [{"name": p["metadata"]["name"], "namespace": p["metadata"]["namespace"]} for p in policies],
        "pods": [{"name": item["metadata"]["name"], "status": item["status"]["phase"]} 
                 for item in pods_info.get("items", [])]
    }

    # Save to JSON
    import os
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "w") as f:
        json.dump(report, f, indent=2)

    print(f"{'='*60}")
    print(f"Summary:")
    print(f"  Tests: {passed_tests}/{total_tests} passed ({success_rate:.1f}%)")
    print(f"  Allowed: {total_allowed} | Blocked: {total_blocked}")
    print(f"  Unauthorized attempts: {unauthorized_attempts}")
    print(f"  Avg latency: {avg_latency*1000:.0f}ms")
    print(f"  Results saved to: {output_path}")
    print(f"{'='*60}\n")

    return report


if __name__ == "__main__":
    run_monitoring_cycle()
    