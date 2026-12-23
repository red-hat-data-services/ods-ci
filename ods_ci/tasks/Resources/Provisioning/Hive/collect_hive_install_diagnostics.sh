#!/usr/bin/env bash
# Best-effort collection of Hive installer diagnostics while the provision pod exists.
# Intended to run alongside `oc logs -f`; failures must not change provisioning results.
set -uo pipefail

readonly POLL_INTERVAL="${HIVE_DIAGNOSTICS_POLL_INTERVAL:-10}"

log() {
    printf -- '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*"
}

usage() {
    echo "Usage: $0 <namespace> <label-selector> <output-dir> <cluster-name> <timeout-seconds>" >&2
}

if [[ $# -ne 5 ]]; then
    usage
    exit 64
fi

namespace="$1"
label_selector="$2"
output_dir="$3"
cluster_name="$4"
timeout_seconds="$5"

if ! [[ "${timeout_seconds}" =~ ^[1-9][0-9]*$ ]]; then
    log "ERROR: timeout must be a positive integer, got '${timeout_seconds}'"
    exit 64
fi

mkdir -p "${output_dir}"
error_log="${output_dir}/${cluster_name}_diagnostics_collector_errors.log"
readonly error_log

pods_output=""
pod=""
bundle=""
console_copied=false
installer_log_copied=false
tmp_file=""

cleanup() {
    if [[ -n "${tmp_file}" ]]; then
        rm -f "${tmp_file}"
    fi
}
trap cleanup EXIT
trap 'log "Hive diagnostics collector stopped"; exit 0' TERM
trap 'exit 130' INT

pod_names() {
    oc get pods \
        --namespace "${namespace}" \
        --selector "${label_selector}" \
        --field-selector=status.phase=Running \
        --output jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' \
        2>>"${error_log}"
}

find_bundle() {
    local selected_pod="$1"
    oc exec \
        --request-timeout=30s \
        --namespace "${namespace}" \
        --container installer \
        "${selected_pod}" \
        -- sh -c 'latest=""; for candidate in /output/log-bundle-*.tar.gz; do
            if [ -f "$candidate" ]; then latest="$candidate"; fi
        done; if [ -n "$latest" ]; then printf "%s\n" "$latest"; fi'
}

copy_remote_file() {
    local selected_pod="$1"
    local remote_path="$2"
    local destination="$3"
    local temporary="${destination}.tmp.$$"

    tmp_file="${temporary}"
    if ! oc exec \
        --request-timeout=30s \
        --namespace "${namespace}" \
        --container installer \
        "${selected_pod}" \
        -- sh -c 'cat -- "$1"' _ "${remote_path}" \
        >"${temporary}" 2>>"${error_log}"
    then
        rm -f "${temporary}"
        tmp_file=""
        return 1
    fi
    if [[ ! -s "${temporary}" ]]; then
        rm -f "${temporary}"
        tmp_file=""
        return 1
    fi
    mv -f "${temporary}" "${destination}"
    tmp_file=""
}

copy_bundle() {
    local selected_pod="$1"
    local remote_bundle="$2"
    local bundle_name
    bundle_name="$(basename "${remote_bundle}")"
    local destination="${output_dir}/${cluster_name}_${bundle_name}"
    local temporary="${destination}.tmp.$$"

    tmp_file="${temporary}"
    if ! oc exec \
        --request-timeout=2m \
        --namespace "${namespace}" \
        --container installer \
        "${selected_pod}" \
        -- sh -c 'cat -- "$1"' _ "${remote_bundle}" \
        >"${temporary}" 2>>"${error_log}"
    then
        rm -f "${temporary}"
        tmp_file=""
        return 1
    fi

    if [[ -s "${temporary}" ]] \
        && gzip -t "${temporary}" 2>>"${error_log}" \
        && tar -tzf "${temporary}" >/dev/null 2>>"${error_log}"
    then
        mv -f "${temporary}" "${destination}"
        (cd "$(dirname "${destination}")" && sha256sum "$(basename "${destination}")" >"${destination}.sha256")
        log "Preserved Hive install log bundle at ${destination}"
        tmp_file=""
        return 0
    fi

    if [[ -s "${temporary}" ]]; then
        mv -f "${temporary}" "${destination}.partial"
        log "Preserved incomplete or invalid bundle candidate at ${destination}.partial"
    else
        rm -f "${temporary}"
        log "Hive install log bundle is present but empty: ${remote_bundle}"
    fi
    tmp_file=""
    return 1
}

deadline=$((SECONDS + timeout_seconds))
log "Starting Hive diagnostics collector for ${cluster_name} in namespace ${namespace} (timeout ${timeout_seconds}s)"

while (( SECONDS < deadline )); do
    if ! pods_output="$(pod_names)"; then
        sleep "${POLL_INTERVAL}"
        continue
    fi

    while IFS= read -r pod; do
        [[ -n "${pod}" ]] || continue

        if [[ "${console_copied}" != true ]]; then
            if copy_remote_file "${pod}" /tmp/openshift-install-console.log \
                "${output_dir}/${cluster_name}_hive_installer_console.log"
            then
                console_copied=true
                log "Preserved Hive installer console log"
            fi
        fi

        if [[ "${installer_log_copied}" != true ]]; then
            if copy_remote_file "${pod}" /output/.openshift_install.log \
                "${output_dir}/${cluster_name}_openshift_install.log"
            then
                installer_log_copied=true
                log "Preserved openshift-install log"
            fi
        fi

        if bundle="$(find_bundle "${pod}")" && [[ -n "${bundle}" ]]; then
            if copy_bundle "${pod}" "${bundle}"; then
                exit 0
            fi
        fi
    done <<<"${pods_output}"

    sleep "${POLL_INTERVAL}"
done

log "Timed out waiting for a Hive install log bundle; diagnostics may be incomplete"
exit 1
