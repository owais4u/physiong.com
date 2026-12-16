#!/usr/bin/env bash

# Read simple KEY=value files without evaluating them as shell code.
env_file_export_allowlist() {
  local file_path="$1" line key value allowed_key allowed=" ${*:2} "
  [[ -f "$file_path" ]] || { echo "Environment file not found: $file_path" >&2; return 1; }
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" == \#* || "$line" != *=* ]] && continue
    key="${line%%=*}"
    value="${line#*=}"
    [[ "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || continue
    for allowed_key in ${allowed}; do
      if [[ "$key" == "$allowed_key" ]]; then
        export "$key=$value"
        break
      fi
    done
  done < "$file_path"
}
