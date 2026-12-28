# Source of video.json (Grafana dashboard "Vidéo"). Regenerate after editing:
#   jq -n -f video.jq > video.json
# Data: Radarr, Sonarr, Prowlarr (exportarr sidecars), cAdvisor for Jellyfin (its own metrics
# are only switched on in its config file, on its volume).
def ds: {type: "prometheus", uid: "victoriametrics"};
def pos(x; y; w; h): {x: x, y: y, w: w, h: h};
def row(t; y): {type: "row", title: t, collapsed: false, gridPos: pos(0; y; 24; 1), panels: []};
def stat(t; x; y; color; unit; expr; desc): {
  type: "stat", title: t, description: desc, datasource: ds, gridPos: pos(x; y; 4; 4),
  options: {colorMode: "background_solid", graphMode: "area", textMode: "value", justifyMode: "center",
    reduceOptions: {calcs: ["lastNotNull"], values: false}},
  fieldConfig: {defaults: {unit: unit, color: {mode: "fixed", fixedColor: color}}, overrides: []},
  targets: [{refId: "A", datasource: ds, expr: expr, instant: false, range: true}]};
def ts(t; x; y; w; unit; desc; targets): {
  type: "timeseries", title: t, description: desc, datasource: ds, gridPos: pos(x; y; w; 8),
  options: {legend: {displayMode: "list", placement: "bottom"}, tooltip: {mode: "multi", sort: "desc"}},
  fieldConfig: {defaults: {unit: unit, min: 0, custom: {lineWidth: 2, fillOpacity: 10}}, overrides: []},
  targets: [targets[] | {refId: .[0], datasource: ds, expr: .[1], legendFormat: .[2], range: true, instant: false}]};
def bars(t; x; y; w; unit; desc; expr; legend): {
  type: "bargauge", title: t, description: desc, datasource: ds, gridPos: pos(x; y; w; 8),
  options: {orientation: "horizontal", displayMode: "basic", showUnfilled: false,
    reduceOptions: {calcs: ["lastNotNull"], values: false}},
  fieldConfig: {defaults: {unit: unit, min: 0, color: {mode: "fixed", fixedColor: "#18b3e0"}}, overrides: []},
  targets: [{refId: "A", datasource: ds, expr: expr, legendFormat: legend, instant: true, range: false}]};
def ns: "namespace=\"media\"";

{
  uid: "homelab-video", title: "Vidéo", tags: ["homelab", "media"], timezone: "browser",
  schemaVersion: 39, editable: false, graphTooltip: 1, refresh: "1m",
  time: {from: "now-24h", to: "now"},
  panels: [
    row("Films et séries"; 0),
    stat("Films"; 0; 1; "#18b3e0"; "none"; "max(radarr_movie_downloaded_total)"; "Films présents sur le NAS."),
    stat("Films manquants"; 4; 1; "#ff7a1a"; "none"; "max(radarr_movie_missing_total)"; "Suivis dans Radarr, sans fichier."),
    stat("Séries"; 8; 1; "#7b2ff7"; "none"; "max(sonarr_series_total)"; "Séries suivies dans Sonarr."),
    stat("Épisodes"; 12; 1; "#18b39b"; "none"; "max(sonarr_episode_downloaded_total)"; "Épisodes présents sur le NAS."),
    stat("Épisodes manquants"; 16; 1; "#ff7a1a"; "none"; "max(sonarr_episode_missing_total)"; "Diffusés et suivis, sans fichier."),
    stat("Libre sur le NAS"; 20; 1; "#18b39b"; "bytes"; "min(radarr_rootfolder_freespace_bytes)"; "NAS vidéo, à travers le tailnet."),

    row("Téléchargements"; 5),
    ts("File d'attente"; 0; 6; 12; "none"; "Radarr et Sonarr, par état. importBlocked ou importPending qui dure : à regarder à la main."; [
      ["A", "sum by (download_state) (radarr_queue_total)", "films : {{download_state}}"],
      ["B", "sum by (download_state) (sonarr_queue_total)", "séries : {{download_state}}"]]),
    ts("Débit du pod qBittorrent"; 12; 6; 12; "Bps"; "VPN compris : qBittorrent et slskd partagent ce pod."; [
      ["A", "sum(rate(container_network_receive_bytes_total{namespace=\"music\",pod=~\"qbittorrent-.*\",interface=\"eth0\"}[5m]))", "reçu"],
      ["B", "sum(rate(container_network_transmit_bytes_total{namespace=\"music\",pod=~\"qbittorrent-.*\",interface=\"eth0\"}[5m]))", "envoyé"]]),

    row("Bibliothèque"; 14),
    stat("Taille des films"; 0; 15; "#ffcf5a"; "bytes"; "max(radarr_movie_filesize_total)"; ""),
    stat("Taille des séries"; 0; 19; "#ffcf5a"; "bytes"; "max(sonarr_series_filesize_bytes)"; ""),
    bars("Films par qualité"; 4; 15; 10; "none"; ""; "sort_desc(sum by (quality) (radarr_movie_quality_total) > 0)"; "{{quality}}"),
    bars("Demandes par indexeur (24 h)"; 14; 15; 10; "none"; "Recherches envoyées par Prowlarr.";
      "sort_desc(sum by (indexer) (increase(prowlarr_indexer_queries_total[24h])) > 0)"; "{{indexer}}"),

    row("Services"; 23),
    ts("Problèmes signalés"; 0; 24; 12; "none"; "Page « État » de chaque application : indexeur en panne, disque absent, client injoignable."; [
      ["A", "sum by (job) ({__name__=~\"(radarr|sonarr|prowlarr)_system_health_issues\"})", "{{job}}"],
      ["B", "sum(prowlarr_indexer_unavailable)", "indexeurs indisponibles"]]),
    ts("Jellyfin : débit envoyé"; 12; 24; 12; "Bps"; "Lectures en cours, vues depuis le réseau du pod."; [
      ["A", "sum(rate(container_network_transmit_bytes_total{\(ns),pod=~\"jellyfin-.*\",interface=\"eth0\"}[5m]))", "envoyé"]]),
    ts("Mémoire"; 0; 32; 12; "bytes"; "Par conteneur."; [
      ["A", "sum by (container) (container_memory_working_set_bytes{\(ns),container!=\"\",container!=\"POD\",container!=\"exportarr\"})", "{{container}}"]]),
    ts("CPU"; 12; 32; 12; "none"; "Cœurs utilisés, par conteneur. Un pic de Jellyfin : transcodage."; [
      ["A", "sum by (container) (rate(container_cpu_usage_seconds_total{\(ns),container!=\"\",container!=\"POD\",container!=\"exportarr\"}[5m]))", "{{container}}"]])
  ]
}
