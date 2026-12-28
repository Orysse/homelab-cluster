# Source of music.json (Grafana dashboard "Musique"). Regenerate after editing:
#   jq -L . -n -f music.jq > music.json
# Data: Navidrome and slskd (their own /metrics), Lidarr (exportarr sidecar), cAdvisor.
include "lib";

board("homelab-music"; "Musique"; ["media"]; "24h"; [
  fig("Titres"; pos(0; 0; 6; 5); "locale"; 64; "max(db_model_totals{job=\"navidrome\",model=\"media\"})"; "Dans Navidrome."),
  fig("Albums"; pos(6; 0; 4; 5); "locale"; 34; "max(db_model_totals{job=\"navidrome\",model=\"album\"})"; "Dans Navidrome."),
  fig("Artistes suivis"; pos(10; 0; 4; 5); "locale"; 34; "max(lidarr_artists_total)"; "Dans Lidarr."),
  fig("Albums manquants"; pos(14; 0; 4; 5); "locale"; 34; "max(lidarr_albums_missing_total)"; "Demandés dans Lidarr, pas encore complets."),
  meter("NAS occupé"; pos(18; 0; 6; 5); used("lidarr"; "music-nas"); "NAS familial. Ambre à 85 %, rouge à 95 %."),

  line("Soulseek"; pos(0; 5; 18; 9); "Bps"; "Débit total des transferts en cours."; [
    ["A", "sum(slskd_transfers_downloads_in_progress_speed_total_current)", "Reçu", accent],
    ["B", "sum(slskd_transfers_uploads_in_progress_speed_total_current)", "Partagé", second]]),
  fig("En cours"; pos(18; 5; 3; 4); "none"; 30; "sum(slskd_transfers_downloads_in_progress_files_current)"; "Fichiers en réception."),
  fig("En file"; pos(21; 5; 3; 4); "none"; 30; "sum(slskd_transfers_downloads_queued_files_current)"; "Fichiers en attente chez les autres utilisateurs."),
  fig("Reçus"; pos(18; 9; 3; 5); "none"; 30; "round(sum(increase(slskd_transfers_downloads_completed_succeeded[24h])))"; "Fichiers terminés sur 24 h."),
  watch("Échecs"; pos(21; 9; 3; 5); "none"; 30; 10; 50; "round(sum(increase(slskd_transfers_downloads_completed_failed[24h])))"; "Sur 24 h : refusés, annulés ou coupés. Ambre à 10, rouge à 50."),

  rank("Lectures par application, 24 h"; pos(0; 14; 12; 8); "none";
    "sort_desc(round(sum by (client) (increase(http_request_count{job=\"navidrome\",endpoint=~\".*stream.*\"}[24h]))) > 0)"; "{{client}}"; "Morceaux demandés à Navidrome."),
  issues(pos(12; 14; 12; 8); "lidarr"),

  rank("Mémoire"; pos(0; 22; 12; 8); "bytes"; "sort_desc(\(mem("music")))"; "{{container}}"; "Par conteneur, maintenant."),
  rank("CPU, moyenne sur 1 h"; pos(12; 22; 12; 8); "percentunit"; cpu("music"); "{{container}}"; "100 % = un cœur.")
])
