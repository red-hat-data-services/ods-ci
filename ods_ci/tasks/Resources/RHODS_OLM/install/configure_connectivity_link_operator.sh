#!/bin/bash
set -euo pipefail

echo ">> Waiting for Kuadrant resource to be ready"

# RHOAIENG-45788 showed Kuadrant can race Authorino. The previous 60s+1 restart
# is insufficient on ROSA HCP stage (builds #18631/#18632). Retry with longer
# timeouts, ensure operator deployment is Available between attempts, and dump
# diagnostics for must-gather.
for attempt in 1 2 3; do
    # Apply on every attempt: a transient failure must not leave the readiness
    # checks waiting for a Kuadrant CR that was never created.
    if ! oc create namespace kuadrant-system --dry-run=client -o yaml | oc apply -f -; then
        echo ">> WARNING: could not apply kuadrant-system namespace (attempt ${attempt}); continuing" >&2
    fi

    cr_apply_failed=0
    if ! oc apply -f - <<EOF
apiVersion: kuadrant.io/v1beta1
kind: Kuadrant
metadata:
  name: kuadrant
  namespace: kuadrant-system
EOF
    then
        cr_apply_failed=1
        echo ">> WARNING: could not apply Kuadrant CR (attempt ${attempt}); continuing to readiness check" >&2
    fi

    if oc wait --for=condition=ready kuadrant kuadrant -n kuadrant-system --timeout=180s; then
        echo ">> Kuadrant resource ready (attempt ${attempt})"
        exit 0
    fi
    echo ">> Kuadrant resource NOT ready (attempt ${attempt}/3), collecting diagnostics" >&2
    oc get kuadrant kuadrant -n kuadrant-system -o yaml 2>&1 | head -n 200 || true
    oc get pods -n kuadrant-system 2>&1 || true
    oc get csv -n kuadrant-system 2>&1 || true
    oc get subscription -n kuadrant-system 2>&1 || true
    oc describe kuadrant kuadrant -n kuadrant-system 2>&1 | tail -n 100 || true
    # Fail fast only when the active rhcl-operator CSV is Failed. Other
    # operators may share this namespace; their failures must not abort our
    # recovery attempts. installedCSV is the active one; currentCSV is only a
    # fallback for subscriptions that have not populated installedCSV yet.
    rhcl_csv=$(oc get subscription rhcl-operator -n kuadrant-system \
        -o jsonpath='{.status.installedCSV}' 2>/dev/null || true)
    if [[ -z "${rhcl_csv}" ]]; then
        rhcl_csv=$(oc get subscription rhcl-operator -n kuadrant-system \
            -o jsonpath='{.status.currentCSV}' 2>/dev/null || true)
    fi
    if [[ -n "${rhcl_csv}" ]]; then
        csv_phase=$(oc get csv "${rhcl_csv}" -n kuadrant-system \
            -o jsonpath='{.status.phase}' 2>/dev/null || true)
        if [[ "${csv_phase}" == "Failed" ]]; then
            echo ">> rhcl-operator CSV '${rhcl_csv}' is Failed, aborting retries" >&2
            oc get csv "${rhcl_csv}" -n kuadrant-system -o yaml 2>&1 | tail -n 100 || true
            break
        fi
    fi

    if [[ "${attempt}" -lt 3 ]]; then
        if [[ "${cr_apply_failed}" -eq 1 ]]; then
            # Restarting the operator cannot recreate a missing Kuadrant CR.
            # Skip the restart and let the next attempt re-apply it.
            echo ">> Kuadrant CR apply failed; skipping operator restart and retrying apply next attempt" >&2
        else
            echo ">> Restarting Kuadrant operator (attempt ${attempt}) — most likely Authorino race" >&2
            old_pods=()
            read -r -a old_pods <<< "$(oc get pod -l app=kuadrant -n kuadrant-system \
                -o jsonpath='{.items[*].metadata.name}' 2>/dev/null || true)"
            oc delete pod -l app=kuadrant -n kuadrant-system --ignore-not-found 2>&1 || true
            if ((${#old_pods[@]} > 0)); then
                oc wait --for=delete pod "${old_pods[@]}" -n kuadrant-system --timeout=60s 2>&1 || true
            fi
            oc wait --for=condition=Available deployment -l app=kuadrant -n kuadrant-system --timeout=120s 2>&1 || true
            echo ">> Retrying Kuadrant ready check (next attempt $((attempt+1)))" >&2
        fi
    fi
done

echo ">> ERROR: Kuadrant resource did not become ready (last attempt ${attempt}/3)" >&2
exit 1
