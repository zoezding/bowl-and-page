#!/bin/sh
# Compiles the rules and the food table into build/policy/, the form that swift-opa can load.
# Needs OPA 1.23: https://www.openpolicyagent.org/docs/#1-download-opa
set -eu
cd "$(dirname "$0")/.."

rm -rf build/policy
mkdir -p build/policy
opa build --target plan --entrypoint badges/badge --entrypoint badges/fitting \
  --output build/bundle.tar.gz policy/badges.rego foods:content/foods.json
tar -xzf build/bundle.tar.gz -C build/policy
rm build/bundle.tar.gz
