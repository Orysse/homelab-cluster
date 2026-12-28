# Source of overview.json (Grafana dashboard "Vue d'ensemble"). Regenerate after editing:
#   jq -L . -n -f overview.jq > overview.json
# The physical host (node exporter on nuc1, job "node") and the cluster running on it
# (node exporter in the VM, kube-state-metrics, CloudNativePG, Flux), on one page.
include "lib";
def host: "job=\"node\"";
def vms: "job=\"prometheus-node-exporter\"";
def busy(sel): "1 - avg(rate(node_cpu_seconds_total{\(sel),mode=\"idle\"}[5m]))";
def swap(sel): "node_memory_SwapTotal_bytes{\(sel)} - node_memory_SwapFree_bytes{\(sel)}";

board("homelab-overview"; "Vue d'ensemble"; []; "24h"; [
  watch("Flux en échec"; pos(0; 0; 6; 5); "none"; 64; 1; 1; "count(gotk_resource_info{ready=\"False\"}) or vector(0)";
    "Kustomizations et HelmReleases non prêtes : flux get all -A."),
  low("Nœuds prêts"; pos(6; 0; 4; 5); "none"; 34; 1; 1; "sum(kube_node_status_condition{condition=\"Ready\",status=\"true\"}) or vector(0)"; "Nœuds Kubernetes Ready."),
  watch("Redémarrages, 1 h"; pos(10; 0; 4; 5); "none"; 34; 5; 20; "round(sum(increase(kube_pod_container_status_restarts_total[1h])))";
    "Conteneurs redémarrés. Un redémarrage de la VM les compte tous, pendant une heure."),
  watch("Dernière sauvegarde"; pos(14; 0; 5; 5); "dtdurations"; 26; 691200; 1296000; "time() - max(barman_cloud_cloudnative_pg_io_last_available_backup_timestamp)";
    "Sauvegarde de base PostgreSQL vers Garage, chaque dimanche ; les journaux partent en continu. Ambre après 8 jours."),
  low("Certificat"; pos(19; 0; 5; 5); "dtdurations"; 26; 1728000; 604800; "min(certmanager_certificate_expiration_timestamp_seconds) - time()";
    "Le premier à expirer. cert-manager renouvelle 30 jours avant ; ambre sous 20 jours."),

  meter("Disque de nuc1"; pos(0; 5; 6; 4); "max(1 - node_filesystem_avail_bytes{\(host),fstype=\"btrfs\"} / node_filesystem_size_bytes{\(host),fstype=\"btrfs\"})";
    "Une seule pool btrfs : VM, sauvegardes, métriques. Ambre à 85 %."),
  low("Mémoire disponible"; pos(6; 5; 4; 4); "bytes"; 26; 1610612736; 805306368; "node_memory_MemAvailable_bytes{\(host)}"; "nuc1, après la VM. Ambre sous 1,5 Gio."),
  watch("Température"; pos(10; 5; 4; 4); "celsius"; 26; 80; 95; "max(node_hwmon_temp_celsius{\(host)})"; "Capteur le plus chaud de nuc1."),
  fig("Allumé depuis"; pos(14; 5; 5; 4); "dtdurations"; 26; "time() - node_boot_time_seconds{\(host)}"; "nuc1."),
  fig("Pods"; pos(19; 5; 5; 4); "none"; 26; "sum(kube_pod_status_phase{phase=\"Running\"})"; "En marche."),

  line("CPU"; pos(0; 9; 12; 8); "percentunit"; "Part occupée."; [
    ["A", busy(host), "nuc1", accent], ["B", busy(vms), "cluster", second]]),
  line("Mémoire disponible"; pos(12; 9; 12; 8); "bytes"; ""; [
    ["A", "node_memory_MemAvailable_bytes{\(host)}", "nuc1", accent], ["B", "sum(node_memory_MemAvailable_bytes{\(vms)})", "cluster", second]]),

  rank("Mémoire par namespace"; pos(0; 17; 12; 10); "bytes";
    "sort_desc(topk(12, sum by (namespace) (container_memory_working_set_bytes{container!=\"\",container!=\"POD\"})))"; "{{namespace}}"; "Maintenant."),
  rank("CPU par namespace, moyenne sur 1 h"; pos(12; 17; 12; 10); "percentunit";
    "sort_desc(topk(12, sum by (namespace) (rate(container_cpu_usage_seconds_total{container!=\"\",container!=\"POD\"}[1h]))))"; "{{namespace}}"; "100 % = un cœur.")
])
