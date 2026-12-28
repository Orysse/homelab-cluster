# Source of vulnerabilities.json (Grafana dashboard "Vulnérabilités"). Regenerate after editing:
#   jq -L . -n -f vulnerabilities.jq > vulnerabilities.json
# Data: the daily Trivy scan of the running images, on the monitoring host (homelab-nix
# trivy.nix). Details of an image's vulnerabilities: on that host (docs there).
include "lib";
def qi(id; expr): {refId: id, datasource: ds, expr: expr, instant: true, range: false, format: "table"};
def v(sev; fixable): "max by (image) (trivy_image_vulnerabilities\(if fixable then "_fixable" else "" end){severity=\"\(sev)\"})";
def total(sev): "sum(max by (image) (trivy_image_vulnerabilities_fixable{severity=\"\(sev)\"}))";

board("homelab-vulnerabilities"; "Vulnérabilités"; ["security", "trivy"]; "30d"; [
  watch("Critiques corrigeables"; pos(0; 0; 6; 5); "locale"; 64; 1; 1; total("CRITICAL"); "Une version corrigée existe : mettre à jour l'image."),
  fig("Hautes corrigeables"; pos(6; 0; 4; 5); "locale"; 34; total("HIGH"); "CVE hautes avec une version corrigée."),
  fig("Critiques, toutes"; pos(10; 0; 4; 5); "locale"; 34; "sum(\(v("CRITICAL"; false)))"; "Corrigées en amont ou non."),
  watch("Scans en échec"; pos(14; 0; 5; 5); "none"; 34; 1; 5; "count(max by (image) (trivy_image_scan_success) == 0) or vector(0)";
    "Registre injoignable, limite de requêtes ou image non supportée : journalctl -u trivy-scan sur nuc1."),
  watch("Dernier scan"; pos(19; 0; 5; 5); "dtdurations"; 26; 129600; 259200; "time() - max(trivy_last_run_timestamp_seconds)"; "Chaque nuit vers 04:30. Ambre après 36 h."),

  (line("Corrigeables, par gravité"; pos(0; 5; 24; 8); "locale"; ""; [
    ["A", total("CRITICAL"), "Critiques", bad], ["B", total("HIGH"), "Hautes", warn], ["C", total("MEDIUM"), "Moyennes", muted]])
    | .fieldConfig.defaults.custom.lineInterpolation = "stepAfter"),

  {type: "table", title: "Par image", datasource: ds, gridPos: pos(0; 13; 24; 18),
    options: {showHeader: true, sortBy: [{displayName: "Critiques corrigeables", desc: true}], cellHeight: "sm"},
    fieldConfig: {defaults: {custom: {align: "auto", filterable: true}}, overrides: [
      {matcher: {id: "byName", options: "Critiques corrigeables"}, properties: [
        {id: "custom.width", value: 210},
        {id: "custom.cellOptions", value: {type: "color-text"}}, {id: "color", value: {mode: "thresholds"}},
        {id: "thresholds", value: {mode: "absolute", steps: [{color: "text", value: null}, {color: bad, value: 1}]}}]},
      {matcher: {id: "byName", options: "image"}, properties: [{id: "custom.width", value: 560}, {id: "displayName", value: "Image"}]}]},
    targets: [
      qi("A"; v("CRITICAL"; true)), qi("B"; v("CRITICAL"; false)),
      qi("C"; v("HIGH"; true)), qi("D"; v("HIGH"; false)), qi("E"; v("MEDIUM"; false))],
    transformations: [
      {id: "merge", options: {}},
      {id: "organize", options: {
        excludeByName: {Time: true},
        renameByName: {"Value #A": "Critiques corrigeables", "Value #B": "Critiques",
          "Value #C": "Hautes corrigeables", "Value #D": "Hautes", "Value #E": "Moyennes"},
        indexByName: {image: 0, "Value #A": 1, "Value #B": 2, "Value #C": 3, "Value #D": 4, "Value #E": 5}}}]}
])
