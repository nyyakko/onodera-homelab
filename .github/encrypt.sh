find applications -mindepth 2 -type f -name '*-secrets.yaml' ! -name '*.enc.yaml' | while IFS= read -r src; do
  dst="${src%-secrets.yaml}-secrets.enc.yaml"
  sops --indent=2 --encrypt "$src" > "$dst"
done
