#!/usr/bin/env bash
# Run from the root of the evidence branch in a clone of YashKumar-404/meshery.
# Also fetch fix/permission-keys-base-url and fix/compatibility-run-details.
# Requires Hugo, Chromium (set CHROME if needed), Node, and in pr-evidence/ run
# npm install --no-save playwright@1.62.1 xlsx@0.18.4
set -eu
base=94c1da6afec6e7eb6b3bede13f4178aa5b38dda2
permissions=1b04b268b6fd9a5cb81b7b563f36c6dde38b3414
matrix=f72d96bd3c9bf31c0fbf42ff16f5d174af691aee
repo=$PWD
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
copy_file() {
  mkdir -p "$(dirname "$2")"
  git -C "$repo" show "$1:${3:-$2}" > "$2"
}
copy_file "$base" docs/content/en/project/compatibility/meshery-istio/01-04-2023-08-13-01_6db2ab99.md
copy_file "$base" docs/content/en/project/compatibility/meshery-istio/02-22-2022-19-33-02_54019554.md
copy_file "$base" docs/content/en/project/compatibility/meshery-istio/05-04-2022-18-59-05_6bd30897.md
copy_file "$base" docs/content/en/project/compatibility/meshery-istio/05-24-2022-18-29-05_6570f148.md
copy_file "$base" docs/content/en/project/compatibility/meshery-istio/06-09-2023-15-34-06_c854864c.md
copy_file "$base" docs/content/en/project/compatibility/meshery-istio/07-19-2023-22-46-07_4f4a3148.md
copy_file "$base" docs/content/en/project/compatibility/meshery-istio/2021-12-20_18-51-22.md
copy_file "$base" docs/content/en/project/compatibility/meshery-istio/2021-12-20_18-52-48.md
copy_file "$base" docs/content/en/project/compatibility/meshery-istio/2021-12-20_18-53-17.md
copy_file "$base" docs/content/en/project/compatibility-matrix/_index.md
copy_file "$base" docs/content/en/project/compatibility-matrix/meshery-istio-past-results.md
copy_file "$base" docs/layouts/compatibility-matrix/single.html
copy_file "$base" docs/layouts/partials/compatibility/test-runs.html
copy_file "$base" docs/layouts/shortcodes/integration-tests.html
copy_file "$base" docs/layouts/shortcodes/permissions.html
copy_file "$base" docs/static/excel/keys.csv
copy_file "$base" docs/static/project/compatibility-matrix/images/service-meshes/failing.svg docs/content/en/project/compatibility-matrix/images/service-meshes/failing.svg
copy_file "$base" docs/static/project/compatibility-matrix/images/service-meshes/istio.svg docs/content/en/project/compatibility-matrix/images/service-meshes/istio.svg
copy_file "$base" docs/static/project/compatibility-matrix/images/service-meshes/kubernetes-icon-color.svg docs/content/en/project/compatibility-matrix/images/service-meshes/kubernetes-icon-color.svg
copy_file "$base" docs/static/project/compatibility-matrix/images/service-meshes/passing.svg docs/content/en/project/compatibility-matrix/images/service-meshes/passing.svg
mkdir -p docs
cat > docs/hugo.toml <<'END_FIXTURE'
baseURL = "https://docs.example.org/pr/42/"
contentDir = "content/en"
[markup.goldmark.renderer]
unsafe = true
END_FIXTURE
mkdir -p docs/layouts/_default
cat > docs/layouts/_default/baseof.html <<'END_FIXTURE'
<!doctype html><html><head><meta charset="utf-8">
<style>:root{--color-primary-medium:#e3f1f5;--color-primary-light:white;--color-primary-dark:#345;--color-secondary-dark:#203040}body{font:16px/1.45 sans-serif;margin:20px;color:#203040}h1{font-size:24px}h2,h3{font-size:19px}a{color:#007b80}table{border-collapse:collapse;margin-top:16px}td,th{font-size:14px;padding:10px;border-bottom:1px solid #d2dfe2}th{background:#233f4a;color:white}input{accent-color:teal}</style></head>
<body>{{ block "main" . }}{{ end }}</body></html>
END_FIXTURE
mkdir -p docs/layouts/_default
cat > docs/layouts/_default/single.html <<'END_FIXTURE'
{{ define "main" }}<h1>{{ .Title }}</h1>{{ .Content }}{{end}}
END_FIXTURE
mkdir -p docs/content/en/reference
cat > docs/content/en/reference/permissions.md <<'END_FIXTURE'
---
title: Permission Keys
---
{{< permissions >}}
END_FIXTURE
mkdir -p docs/content/en
cat > docs/content/en/integration.md <<'END_FIXTURE'
---
title: Integration tests
---
{{< integration-tests >}}
END_FIXTURE
build() {
  hugo -s docs -d "$PWD/$1" -b "https://docs.example.org${2:-/pr/42/}" --quiet
}
build before
build root-before /
copy_file "$permissions" docs/layouts/shortcodes/permissions.html
copy_file "$matrix" docs/layouts/shortcodes/integration-tests.html
copy_file "$matrix" docs/layouts/compatibility-matrix/single.html
build after
build root-after /
node "$repo/pr-evidence/verify.cjs"
