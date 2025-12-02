import subprocess
import yaml
from typing import Optional, Tuple

def run_curl_from_pod(
    source_namespace: str,
    source_pod: str,
    url: str,
    timeout: int = 5,
) -> Tuple[Optional[str], Optional[str]]:
    cmd = [
        "kubectl", "exec", "-n", source_namespace, source_pod, "--",
        "curl", "-s", "-o", "/dev/null", "-w", "%{http_code}",
        "--max-time", str(timeout),
        url
    ]

    result = subprocess.run(cmd, capture_output=True, text=True)

    if result.returncode != 0:
        return None, result.stderr.strip() or result.stdout.strip()

    return result.stdout.strip(), None


def evaluate(expected: str, status_code: Optional[str], error: Optional[str]) -> bool:
    if expected == "allow":
        if status_code is None:
            return False
        return status_code.startswith("2") or status_code.startswith("3")

    if expected == "deny":
        if error is not None or status_code is None:
            return True
        if status_code.startswith("4") or status_code.startswith("5"):
            return True
        return False

    raise ValueError(f"Unknown expected result: {expected}")


def run_all_tests(config_path="test_cases.yaml"):
    with open(config_path, "r") as f:
        cfg = yaml.safe_load(f)

    tests = cfg.get("tests", [])
    results = []

    for t in tests:
        name = t["name"]
        ns = t["source_namespace"]
        pod = t["source_pod"]
        url = t["target_url"]
        expected = t["expected"]

        print(f"\n=== Running test: {name} ===")
        print(f"From {pod} -> {url} (expect {expected})")

        status_code, error = run_curl_from_pod(ns, pod, url)
        print(f"HTTP status: {status_code}")
        if error:
            print(f"Error: {error}")

        passed = evaluate(expected, status_code, error)
        results.append((name, expected, passed))

    print("\n===== SUMMARY =====")
    passed_count = sum(1 for _, _, p in results if p)
    total = len(results)
    print(f"Passed {passed_count}/{total} tests\n")

    for name, expected, passed in results:
        mark = "✅" if passed else "❌"
        print(f"{mark} {name} (expected {expected})")


if __name__ == "__main__":
    run_all_tests()

