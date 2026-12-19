#!/usr/bin/env bash

# Make Authorino trust the cluster's private ingress CA, so it can fetch OIDC
# metadata from an issuer that is served with the default router certificate.
# The CA goes into the DSCInitialization customCABundle (models-as-a-service
# docs/content/advanced-administration/external-oidc.md:219), and Authorino
# mounts odh-trusted-ca-bundle the way the odh-gitops rhai-on-openshift chart
# does (authorinoTrustedCA). The mount path is not /etc/ssl/certs or
# /etc/pki/tls/certs: with listener TLS on, the operator mounts tls.crt under
# /etc/ssl/certs, which links to /etc/pki/tls/certs in the Authorino image.
# A run where everything is in place changes nothing.

set -euo pipefail
umask 077

DSCI_NAME="${1:-default-dsci}"
AUTHORINO_NAMESPACE="kuadrant-system"
AUTHORINO_NAME="authorino"
TRUSTED_CA_VOLUME="trusted-ca-bundle"
TRUSTED_CA_DIR="/etc/authorino-trusted-ca"
SSL_CERT_DIR_VALUE="${TRUSTED_CA_DIR}:/etc/ssl/certs"
WAIT_TIMEOUT="10m"
ROLLOUT_TIMEOUT="300s"
POLL_ATTEMPTS=60
POLL_INTERVAL_SECONDS=5

for command in oc jq openssl awk; do
  command -v "$command" >/dev/null 2>&1 || {
    echo "Required command not found: $command" >&2
    exit 1
  }
done

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

ingress_bundle_file="$tmp_dir/ingress-ca-bundle.crt"
dsci_ca_bundle_file="$tmp_dir/dsci-ca-bundle.crt"
dsci_patch_file="$tmp_dir/dsci-patch.json"
trusted_bundle_file="$tmp_dir/trusted-ca-bundle.crt"
volumes_patch_file="$tmp_dir/authorino-volumes-patch.json"

desired_volumes="$(jq -cn --arg name "$TRUSTED_CA_VOLUME" --arg path "$TRUSTED_CA_DIR" '{
  defaultMode: 420,
  items: [{name: $name, mountPath: $path,
           configMaps: ["odh-trusted-ca-bundle", "openshift-service-ca.crt"]}]
}')"

# Write each certificate of PEM file $1 to its own file named $2<n>.pem.
split_certificates() {
  local pem_file="$1" prefix="$2"
  awk -v prefix="$prefix" '
    /-----BEGIN CERTIFICATE-----/ { count++; file = prefix count ".pem" }
    file != "" { print > file }
    /-----END CERTIFICATE-----/ { close(file); file = "" }
  ' "$pem_file"
}

# Print the SHA-256 fingerprint of every certificate in PEM file $1.
certificate_fingerprints() {
  local pem_file="$1" directory cert
  directory="$(mktemp -d "$tmp_dir/split.XXXXXX")"
  split_certificates "$pem_file" "$directory/cert-"
  for cert in "$directory"/cert-*.pem; do
    [[ -e "$cert" ]] || continue
    openssl x509 -in "$cert" -noout -fingerprint -sha256
  done
}

# Print the files of the ingress CAs whose fingerprint is missing from PEM file $1.
missing_ingress_cas() {
  local pem_file="$1" present cert
  present="$(certificate_fingerprints "$pem_file")"
  for cert in "${ingress_ca_files[@]}"; do
    if [[ "$present" != *"$(openssl x509 -in "$cert" -noout -fingerprint -sha256)"* ]]; then
      printf '%s\n' "$cert"
    fi
  done
}

echo "Reading the default ingress certificate bundle..."
oc get configmap default-ingress-cert -n openshift-config-managed -o json |
  jq -r '.data["ca-bundle.crt"] // empty' > "$ingress_bundle_file"
if ! grep -q -- '-----BEGIN CERTIFICATE-----' "$ingress_bundle_file"; then
  echo "ConfigMap openshift-config-managed/default-ingress-cert has no certificate in ca-bundle.crt" >&2
  exit 1
fi

# A self-signed CA has subject equal to issuer and CA:TRUE.
split_certificates "$ingress_bundle_file" "$tmp_dir/ingress-cert-"
ingress_ca_files=()
for cert in "$tmp_dir"/ingress-cert-*.pem; do
  subject="$(openssl x509 -in "$cert" -noout -subject -nameopt RFC2253)"
  issuer="$(openssl x509 -in "$cert" -noout -issuer -nameopt RFC2253)"
  constraints="$(openssl x509 -in "$cert" -noout -ext basicConstraints)"
  if [[ "${subject#subject=}" == "${issuer#issuer=}" && "$constraints" == *CA:TRUE* ]]; then
    ingress_ca_files+=("$cert")
  fi
done
if (( ${#ingress_ca_files[@]} == 0 )); then
  echo "The router certificate is not signed by a private cluster CA; nothing to do."
  exit 0
fi

# Refuse Authorino volumes that are not ours before changing anything:
# spec.volumes.items is replaced as a whole by a merge patch.
authorino_json=""
if [[ -n "$(oc get crd authorinos.operator.authorino.kuadrant.io --ignore-not-found -o name)" ]]; then
  authorino_json="$(oc get authorino "$AUTHORINO_NAME" -n "$AUTHORINO_NAMESPACE" \
    --ignore-not-found -o json)"
fi
if [[ -n "$authorino_json" ]] &&
    ! jq -e --argjson desired "$desired_volumes" \
      '(.spec.volumes.items // []) as $items | $items == [] or $items == $desired.items' \
      <<<"$authorino_json" >/dev/null; then
  echo "Authorino ${AUTHORINO_NAMESPACE}/${AUTHORINO_NAME} already has other spec.volumes.items;" \
    "not replacing them. Add the ${TRUSTED_CA_VOLUME} volume by hand: ${desired_volumes}" >&2
  exit 1
fi

echo "Waiting for DSCInitialization ${DSCI_NAME} to be ready..."
oc wait --for=jsonpath='{.status.phase}'=Ready "dscinitialization/${DSCI_NAME}" \
  --timeout="$WAIT_TIMEOUT"

ca_added=false
dsci_json="$(oc get dscinitialization "$DSCI_NAME" -o json)"
jq -r '.spec.trustedCABundle.customCABundle // empty' <<<"$dsci_json" > "$dsci_ca_bundle_file"
missing="$(missing_ingress_cas "$dsci_ca_bundle_file")"
if [[ -n "$missing" ]]; then
  while IFS= read -r cert; do
    [[ -s "$dsci_ca_bundle_file" ]] && printf '\n' >> "$dsci_ca_bundle_file"
    cat "$cert" >> "$dsci_ca_bundle_file"
  done <<<"$missing"
  resource_version="$(jq -r '.metadata.resourceVersion' <<<"$dsci_json")"
  jq -n --arg version "$resource_version" --rawfile ca "$dsci_ca_bundle_file" \
    '{metadata: {resourceVersion: $version},
      spec: {trustedCABundle: {managementState: "Managed", customCABundle: $ca}}}' \
    > "$dsci_patch_file"
  echo "Adding the ingress CA to DSCInitialization ${DSCI_NAME} spec.trustedCABundle.customCABundle..."
  oc patch dscinitialization "$DSCI_NAME" --type=merge --patch-file="$dsci_patch_file"
  ca_added=true
else
  echo "DSCInitialization ${DSCI_NAME} already holds the ingress CA."
fi

echo "Waiting for ${AUTHORINO_NAMESPACE}/odh-trusted-ca-bundle to hold the ingress CA..."
for attempt in $(seq 1 "$POLL_ATTEMPTS"); do
  oc get configmap odh-trusted-ca-bundle -n "$AUTHORINO_NAMESPACE" --ignore-not-found -o json |
    jq -r '.data["odh-ca-bundle.crt"] // empty' > "$trusted_bundle_file"
  if [[ -z "$(missing_ingress_cas "$trusted_bundle_file")" ]]; then
    break
  fi
  if (( attempt == POLL_ATTEMPTS )); then
    echo "ConfigMap ${AUTHORINO_NAMESPACE}/odh-trusted-ca-bundle did not receive the ingress CA in time" >&2
    exit 1
  fi
  sleep "$POLL_INTERVAL_SECONDS"
done

if [[ -z "$authorino_json" ]]; then
  echo "Authorino ${AUTHORINO_NAMESPACE}/${AUTHORINO_NAME} does not exist; nothing more to do."
  exit 0
fi

authorino_changed=false
if ! jq -e --argjson desired "$desired_volumes" '.spec.volumes == $desired' \
    <<<"$authorino_json" >/dev/null; then
  jq -n --argjson desired "$desired_volumes" '{spec: {volumes: $desired}}' > "$volumes_patch_file"
  echo "Mounting odh-trusted-ca-bundle in Authorino at ${TRUSTED_CA_DIR}..."
  oc patch authorino "$AUTHORINO_NAME" -n "$AUTHORINO_NAMESPACE" --type=merge \
    --patch-file="$volumes_patch_file"
  authorino_changed=true
fi

echo "Waiting for deployment/${AUTHORINO_NAME} to mount ${TRUSTED_CA_DIR}..."
for attempt in $(seq 1 "$POLL_ATTEMPTS"); do
  if oc get deployment "$AUTHORINO_NAME" -n "$AUTHORINO_NAMESPACE" -o json 2>/dev/null |
      jq -e --arg name "$TRUSTED_CA_VOLUME" --arg path "$TRUSTED_CA_DIR" \
        'any(.spec.template.spec.containers[].volumeMounts[]?; .name == $name and .mountPath == $path)' \
        >/dev/null; then
    break
  fi
  if (( attempt == POLL_ATTEMPTS )); then
    echo "deployment/${AUTHORINO_NAME} did not mount ${TRUSTED_CA_DIR} in time" >&2
    exit 1
  fi
  sleep "$POLL_INTERVAL_SECONDS"
done

current_cert_dir="$(oc get deployment "$AUTHORINO_NAME" -n "$AUTHORINO_NAMESPACE" -o json |
  jq -r --arg name "$AUTHORINO_NAME" \
    '.spec.template.spec.containers[] | select(.name == $name) | (.env // [])[] |
     select(.name == "SSL_CERT_DIR") | .value')"
if [[ "$current_cert_dir" != "$SSL_CERT_DIR_VALUE" ]]; then
  echo "Setting SSL_CERT_DIR=${SSL_CERT_DIR_VALUE} on deployment/${AUTHORINO_NAME}..."
  oc set env "deployment/${AUTHORINO_NAME}" -n "$AUTHORINO_NAMESPACE" \
    "SSL_CERT_DIR=${SSL_CERT_DIR_VALUE}"
  authorino_changed=true
fi

# Go loads trusted roots once per process, so a new CA needs new pods.
if [[ "$ca_added" == true || "$authorino_changed" == true ]]; then
  echo "Restarting deployment/${AUTHORINO_NAME} to load the trusted CA bundle..."
  oc rollout restart "deployment/${AUTHORINO_NAME}" -n "$AUTHORINO_NAMESPACE"
  oc rollout status "deployment/${AUTHORINO_NAME}" -n "$AUTHORINO_NAMESPACE" \
    --timeout="$ROLLOUT_TIMEOUT"
else
  echo "Authorino already trusts the ingress CA; no change."
fi

echo "Authorino ingress CA trust is ready."
