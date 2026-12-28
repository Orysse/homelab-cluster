# The look shared by our dashboards: include "lib"; then
#   jq -L . -n -f <name>.jq > <name>.json
# One accent, neutral figures; amber and red only mean "look at this".
def accent: "#338ced"; def second: "#e76624"; def warn: "#fbb315"; def bad: "#dc3c3d"; def muted: "#8b8f98";
def ds: {type: "prometheus", uid: "victoriametrics"};
def pos(x; y; w; h): {x: x, y: y, w: w, h: h};
def fixed(c): {mode: "fixed", fixedColor: c};
def steps(a; b; c): {mode: "absolute", steps: [{color: a, value: null}, {color: warn, value: b}, {color: bad, value: c}]};
def one(expr): [{refId: "A", datasource: ds, expr: expr, instant: true, range: false}];
def fig(t; p; unit; size; expr; desc): {
  type: "stat", title: t, description: desc, datasource: ds, gridPos: p, transparent: true,
  options: {colorMode: "none", graphMode: "none", textMode: "value", justifyMode: "auto",
    text: {valueSize: size}, reduceOptions: {calcs: ["lastNotNull"], values: false}},
  fieldConfig: {defaults: {unit: unit, noValue: "–", color: fixed("text")}, overrides: []},
  targets: one(expr)};
# A figure that turns amber or red past its thresholds.
def watch(t; p; unit; size; b; c; expr; desc): fig(t; p; unit; size; expr; desc)
  | .options.colorMode = "value" | .fieldConfig.defaults += {color: {mode: "thresholds"}, thresholds: steps("text"; b; c)};
def meter(t; p; expr; desc): {
  type: "bargauge", title: t, description: desc, datasource: ds, gridPos: p, transparent: true,
  options: {orientation: "horizontal", displayMode: "basic", showUnfilled: true, valueMode: "text",
    sizing: "manual", minVizHeight: 14, maxVizHeight: 18, text: {valueSize: 22}, reduceOptions: {calcs: ["lastNotNull"], values: false}},
  fieldConfig: {defaults: {unit: "percentunit", decimals: 0, min: 0, max: 1, noValue: "–",
    color: {mode: "thresholds"}, thresholds: steps(accent; 0.85; 0.95)}, overrides: []},
  targets: one(expr)};
def rank(t; p; unit; expr; legend; desc): {
  type: "bargauge", title: t, description: desc, datasource: ds, gridPos: p,
  options: {orientation: "horizontal", displayMode: "basic", showUnfilled: true, valueMode: "text", namePlacement: "left",
    sizing: "manual", minVizHeight: 14, maxVizHeight: 18, text: {valueSize: 13},
    reduceOptions: {calcs: ["lastNotNull"], values: false}},
  fieldConfig: {defaults: {unit: unit, min: 0, noValue: "Rien sur la période", color: fixed(accent)}, overrides: []},
  targets: [{refId: "A", datasource: ds, expr: expr, legendFormat: legend, instant: true, range: false}]};
# A figure that turns amber, then red, when it gets too low.
def low(t; p; unit; size; b; c; expr; desc): fig(t; p; unit; size; expr; desc)
  | .options.colorMode = "value" | .fieldConfig.defaults += {color: {mode: "thresholds"},
    thresholds: {mode: "absolute", steps: [{color: bad, value: null}, {color: warn, value: c}, {color: "text", value: b}]}};
# series: [[refId, expr, name, color], ...]
def line(t; p; unit; desc; series): {
  type: "timeseries", title: t, description: desc, datasource: ds, gridPos: p,
  options: {legend: {showLegend: ((series | length) > 1), displayMode: "list", placement: "bottom"},
    tooltip: {mode: "multi", sort: "desc"}},
  fieldConfig: {defaults: {unit: unit, min: 0, noValue: "Pas encore de données",
      custom: {lineWidth: 2, fillOpacity: 8, showPoints: "never", spanNulls: 180000, axisBorderShow: false}},
    overrides: [series[] | {matcher: {id: "byFrameRefID", options: .[0]}, properties: [{id: "color", value: fixed(.[3])}]}]},
  targets: [series[] | {refId: .[0], datasource: ds, expr: .[1], legendFormat: .[2], range: true, instant: false}]};
# What the *arr apps report on their status page (updates left out: Renovate handles them).
def issues(p; apps): {
  type: "table", title: "À regarder", description: "Page d'état des applications.", datasource: ds, gridPos: p,
  options: {showHeader: false, cellHeight: "sm"},
  fieldConfig: {defaults: {noValue: "Rien à signaler", custom: {align: "left", cellOptions: {type: "auto", wrapText: true}}}, overrides: [
    {matcher: {id: "byName", options: "type"}, properties: [{id: "custom.width", value: 90},
      {id: "custom.cellOptions", value: {type: "color-text"}},
      {id: "mappings", value: [{type: "value", options: {
        error: {text: "● panne", color: bad}, warning: {text: "● alerte", color: warn}, notice: {text: "info", color: "text"}}}]}]},
    {matcher: {id: "byName", options: "job"}, properties: [{id: "custom.width", value: 90}]}]},
  targets: [{refId: "A", datasource: ds, instant: true, range: false, format: "table",
    expr: "max by (type, job, message) ({__name__=~\"(\(apps))_system_health_issues\",source!=\"UpdateCheck\"})"}],
  transformations: [{id: "organize", options: {excludeByName: {Time: true, Value: true}, indexByName: {type: 0, job: 1, message: 2}}},
    {id: "sortBy", options: {sort: [{field: "type"}]}}]};
def used(app; pvc): "1 - min(\(app)_rootfolder_freespace_bytes) / max(kubelet_volume_stats_capacity_bytes{persistentvolumeclaim=\"\(pvc)\"})";
def board(id; t; tags; since; panels): {
  uid: id, title: t, tags: (["homelab"] + tags), timezone: "browser",
  schemaVersion: 39, editable: false, graphTooltip: 1, refresh: "1m",
  time: {from: "now-\(since)", to: "now"}, panels: panels};
def mem(ns): "topk(8, sum by (container) (container_memory_working_set_bytes{namespace=\"\(ns)\",container!=\"\",container!~\"POD|exportarr|oauth2-proxy\"}))";
def cpu(ns): "sort_desc(topk(8, sum by (container) (rate(container_cpu_usage_seconds_total{namespace=\"\(ns)\",container!=\"\",container!~\"POD|exportarr|oauth2-proxy\"}[1h]))))";

