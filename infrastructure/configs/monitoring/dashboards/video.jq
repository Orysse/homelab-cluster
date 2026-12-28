# Source of video.json (Grafana dashboard "Vidéo"). Regenerate after editing:
#   jq -L . -n -f video.jq > video.json
# Data: Radarr, Sonarr, Prowlarr (exportarr sidecars), cAdvisor for Jellyfin (its own metrics
# are only switched on in its config file, on its volume).
include "lib";

def net(ns; pod; way): "sum(rate(container_network_\(way)_bytes_total{namespace=\"\(ns)\",pod=~\"\(pod)-.*\",interface=\"eth0\"}[5m]))";
board("homelab-video"; "Vidéo"; ["media"]; "24h"; [
  fig("Films"; pos(0; 0; 6; 5); "locale"; 64; "max(radarr_movie_downloaded_total)"; "Présents sur le NAS."),
  fig("Épisodes"; pos(6; 0; 4; 5); "locale"; 34; "max(sonarr_episode_downloaded_total)"; "Présents sur le NAS."),
  fig("Films manquants"; pos(10; 0; 4; 5); "locale"; 34; "max(radarr_movie_missing_total)"; "Suivis dans Radarr, sans fichier."),
  fig("Épisodes manquants"; pos(14; 0; 4; 5); "locale"; 34; "max(sonarr_episode_missing_total)"; "Diffusés et suivis, sans fichier."),
  meter("NAS occupé"; pos(18; 0; 6; 5); used("radarr"; "abel-video"); "NAS vidéo, à travers le tailnet. Ambre à 85 %, rouge à 95 %."),

  line("Lecture (Jellyfin)"; pos(0; 5; 12; 8); "Bps"; "Débit envoyé par Jellyfin."; [
    ["A", net("media"; "jellyfin"; "transmit"), "Envoyé", accent]]),
  line("Téléchargement (qBittorrent)"; pos(12; 5; 12; 8); "Bps"; "Débit du pod : slskd le partage, la musique compte donc aussi."; [
    ["A", net("music"; "qbittorrent"; "receive"), "Reçu", accent],
    ["B", net("music"; "qbittorrent"; "transmit"), "Envoyé", second]]),

  issues(pos(0; 13; 18; 9); "radarr|sonarr|prowlarr"),
  fig("En file"; pos(18; 13; 3; 4); "none"; 30; "sum(radarr_queue_total or sonarr_queue_total) or vector(0)"; "Radarr et Sonarr."),
  watch("Indexeurs"; pos(21; 13; 3; 4); "none"; 30; 1; 3; "sum(prowlarr_indexer_unavailable) or vector(0)"; "En panne dans Prowlarr. Ambre dès 1, rouge à 3."),
  rank("Films par qualité"; pos(18; 17; 6; 5); "none"; "sort_desc(sum by (quality) (radarr_movie_quality_total) > 0)"; "{{quality}}"; ""),

  rank("Mémoire"; pos(0; 22; 12; 8); "bytes"; "sort_desc(\(mem("media")))"; "{{container}}"; "Par conteneur, maintenant."),
  rank("CPU, moyenne sur 1 h"; pos(12; 22; 12; 8); "percentunit"; cpu("media"); "{{container}}"; "100 % = un cœur. Un pic de Jellyfin : transcodage.")
])
