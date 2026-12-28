# Source of electricity.json (Grafana dashboard "Électricité"). Regenerate after editing:
#   jq -L . -n -f electricity.jq > electricity.json
# Data: recording rules homelab:* on the monitoring host (homelab-nix host/_power-rules.nix).
include "lib";

board("homelab-electricity"; "Électricité"; ["power"]; "7d"; [
  (fig("Coût par mois"; pos(0; 0; 6; 5); "currencyEUR"; 64; "sum(homelab:power_cost_eur_month)";
    "Puissance actuelle sur un mois (730 h), au prix fixe du contrat.") | .fieldConfig.defaults.decimals = 2),
  (fig("Moyenne, 30 j"; pos(6; 0; 4; 5); "currencyEUR"; 34; "sum(avg_over_time(homelab:power_cost_eur_month[30d]))";
    "Coût mensuel estimé, moyenne des 30 derniers jours.") | .fieldConfig.defaults.decimals = 2),
  (fig("Puissance"; pos(10; 0; 4; 5); "watt"; 34; "sum(homelab:host_power_watts)"; "RAPL (CPU, mémoire) + 5 W pour le reste de la machine.") | .fieldConfig.defaults.decimals = 1),
  {type: "text", title: "Une estimation", transparent: true, gridPos: pos(14; 0; 10; 5),
    options: {mode: "markdown", content: "Mesure logicielle, pas un compteur : **RAPL** (CPU et mémoire, lus par le node exporter de nuc1) **+ 5 W** estimés pour le SSD, la carte mère, la carte réseau et les pertes de l'alimentation. Répartition par VM selon leur part du CPU de l'hôte, puis par namespace selon cAdvisor. Prix fixe : 0,25 €/kWh."}},
  line("Puissance"; pos(0; 5; 24; 9); "watt"; "Les VM sont comprises dans l'hôte."; [
    ["A", "sum(homelab:host_power_watts)", "nuc1", accent], ["B", "sum(homelab:vm_power_watts)", "dont VM", second]]),
  rank("Puissance par namespace, moyenne sur 24 h"; pos(0; 14; 24; 10); "watt";
    "sort_desc(topk(12, sum by (namespace) (avg_over_time(homelab:namespace_power_watts[24h]))))"; "{{namespace}}"; "Répartie selon la part de CPU.")
])
