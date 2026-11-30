#!/usr/bin/env bash
set -euo pipefail

fail=0

for f in "$@"; do
  [ -f "$f" ] || continue

  if [[ "$f" =~ (^|/)([^/]+\.sops\.ya?ml|secrets/.*\.ya?ml)$ ]]; then
    if ! yq -e '.sops.mac | test("^ENC\\[AES256_GCM,")' "$f" >/dev/null 2>&1; then
      echo "ERROR: $f is missing a valid SOPS MAC" >&2
      fail=1
      continue
    fi

    if yq -e 'select(.kind == "Secret")' "$f" >/dev/null 2>&1; then
      if ! yq -e '([((.data // {}), (.stringData // {})) | .. | select(kind == "scalar")] | length > 0) and ([((.data // {}), (.stringData // {})) | .. | select(kind == "scalar") | test("^ENC\\[AES256_GCM,")] | all_c(. == true))' "$f" >/dev/null 2>&1; then
        echo "ERROR: $f (Kubernetes Secret) has empty or unencrypted data/stringData scalars" >&2
        fail=1
      fi
    else
      if ! yq -e '([del(.sops) | .. | select(kind == "scalar")] | length > 0) and ([del(.sops) | .. | select(kind == "scalar") | test("^ENC\\[AES256_GCM,")] | all_c(. == true))' "$f" >/dev/null 2>&1; then
        echo "ERROR: $f contains unencrypted scalar values" >&2
        fail=1
      fi
    fi
  elif yq -e 'select(.kind == "Secret")' "$f" >/dev/null 2>&1; then
    if ! yq -e 'select(.kind == "Secret") | (.sops.mac | test("^ENC\\[AES256_GCM,")) and (([((.data // {}), (.stringData // {})) | .. | select(kind == "scalar")] | length > 0) and ([((.data // {}), (.stringData // {})) | .. | select(kind == "scalar") | test("^ENC\\[AES256_GCM,")] | all_c(. == true)))' "$f" >/dev/null 2>&1; then
      echo "ERROR: $f contains an unencrypted Kubernetes Secret manifest" >&2
      fail=1
    fi
  fi
done

exit "$fail"
