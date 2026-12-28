# Source of music.json (Grafana dashboard "Musique"). Regenerate after editing:
#   jq -n -f music.jq > music.json
# Data: Navidrome and slskd (their own /metrics), Lidarr (exportarr sidecar), cAdvisor.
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
def ns: "namespace=\"music\"";

{
  uid: "homelab-music", title: "Musique", tags: ["homelab", "media"], timezone: "browser",
  schemaVersion: 39, editable: false, graphTooltip: 1, refresh: "1m",
  time: {from: "now-24h", to: "now"},
  panels: [
    row("Bibliothèque"; 0),
    stat("Titres"; 0; 1; "#18b3e0"; "none"; "max(db_model_totals{job=\"navidrome\",model=\"media\"})"; "Titres vus par Navidrome."),
    stat("Albums"; 4; 1; "#18b39b"; "none"; "max(db_model_totals{job=\"navidrome\",model=\"album\"})"; "Albums vus par Navidrome."),
    stat("Artistes suivis"; 8; 1; "#7b2ff7"; "none"; "max(lidarr_artists_total)"; "Artistes dans Lidarr."),
    stat("Albums manquants"; 12; 1; "#ff7a1a"; "none"; "max(lidarr_albums_missing_total)"; "Albums demandés dans Lidarr, pas encore complets."),
    stat("Taille"; 16; 1; "#ffcf5a"; "bytes"; "max(lidarr_artists_filesize_bytes)"; "Fichiers rattachés à un artiste dans Lidarr."),
    stat("Libre sur le NAS"; 20; 1; "#18b39b"; "bytes"; "min(lidarr_rootfolder_freespace_bytes)"; "NAS familial."),

    row("Téléchargements (Soulseek)"; 5),
    stat("Débit reçu"; 0; 6; "#18b3e0"; "Bps"; "sum(slskd_transfers_downloads_in_progress_speed_total_current) or vector(0)"; "Téléchargements en cours."),
    stat("En cours"; 4; 6; "#18b39b"; "none"; "sum(slskd_transfers_downloads_in_progress_files_current) or vector(0)"; "Fichiers en cours de réception."),
    stat("En file"; 8; 6; "#ffcf5a"; "none"; "sum(slskd_transfers_downloads_queued_files_current) or vector(0)"; "Fichiers en attente chez les autres utilisateurs."),
    stat("Reçus (24 h)"; 12; 6; "#7b2ff7"; "none"; "sum(increase(slskd_transfers_downloads_completed_succeeded[24h])) or vector(0)"; "Fichiers terminés."),
    stat("Échecs (24 h)"; 16; 6; "#e2135f"; "none"; "sum(increase(slskd_transfers_downloads_completed_failed[24h])) or vector(0)"; "Refusés, annulés ou coupés."),
    stat("Débit partagé"; 20; 6; "#ff7a1a"; "Bps"; "sum(slskd_transfers_uploads_in_progress_speed_total_current) or vector(0)"; "Envois vers les autres utilisateurs."),
    ts("Débit Soulseek"; 0; 10; 12; "Bps"; "Total des transferts en cours."; [
      ["A", "sum(slskd_transfers_downloads_in_progress_speed_total_current)", "reçu"],
      ["B", "sum(slskd_transfers_uploads_in_progress_speed_total_current)", "envoyé"]]),
    ts("Files d'attente"; 12; 10; 12; "none"; "Soulseek par fichier, Lidarr par album."; [
      ["A", "sum(slskd_transfers_downloads_queued_files_current)", "fichiers en file (slskd)"],
      ["B", "sum(slskd_transfers_downloads_in_progress_files_current)", "fichiers en cours (slskd)"],
      ["C", "sum by (download_state) (lidarr_queue_total)", "Lidarr : {{download_state}}"]]),

    row("Écoute (Navidrome)"; 18),
    ts("Lectures par application"; 0; 19; 12; "none"; "Demandes de flux par heure et par client."; [
      ["A", "sum by (client) (increase(http_request_count{job=\"navidrome\",endpoint=~\".*stream.*\"}[1h]))", "{{client}}"]]),
    ts("Requêtes par statut"; 12; 19; 12; "reqps"; "Une hausse des 4xx/5xx signale un client ou un fichier en défaut."; [
      ["A", "sum by (status) (rate(http_request_count{job=\"navidrome\"}[5m]))", "{{status}}"]]),

    row("Services"; 27),
    ts("Mémoire"; 0; 28; 8; "bytes"; "Par conteneur."; [
      ["A", "sum by (container) (container_memory_working_set_bytes{\(ns),container!=\"\",container!=\"POD\"})", "{{container}}"]]),
    ts("CPU"; 8; 28; 8; "none"; "Cœurs utilisés, par conteneur."; [
      ["A", "topk(8, sum by (container) (rate(container_cpu_usage_seconds_total{\(ns),container!=\"\",container!=\"POD\"}[5m])))", "{{container}}"]]),
    ts("Redémarrages (24 h)"; 16; 28; 8; "none"; "Conteneurs redémarrés sur 24 heures glissantes."; [
      ["A", "sum by (container) (increase(kube_pod_container_status_restarts_total{\(ns)}[24h])) > 0", "{{container}}"]])
  ]
}
