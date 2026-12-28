# Source of network.json (Grafana dashboard "Réseau"). Regenerate after editing:
#   jq -L . -n -f network.jq > network.json
# The Gateways (Cilium's Envoy), the flows Hubble sees, and the scanners CrowdSec bans
# (firewall bouncer on the hosts, ADR 0003). The last panel reads the Gateways' access log.
include "lib";
def logs: {type: "victoriametrics-logs-datasource", uid: "victorialogs"};
def class(c): "sum(rate(envoy_http_downstream_rq_xx{envoy_response_code_class=~\"\(c)\"}[5m]))";

board("homelab-network"; "Réseau"; ["network", "security"]; "24h"; [
  (fig("Requêtes par seconde"; pos(0; 0; 6; 5); "none"; 64; "sum(rate(envoy_http_downstream_rq_total[5m]))"; "Toutes les Gateways.")
    | .fieldConfig.defaults.decimals = 1),
  watch("Erreurs 5xx"; pos(6; 0; 4; 5); "percentunit"; 34; 0.01; 0.05;
    "\(class("5")) / sum(rate(envoy_http_downstream_rq_total[5m]))"; "Part des réponses sur 5 minutes. Ambre à 1 %, rouge à 5 %."),
  fig("Connexions"; pos(10; 0; 4; 5); "none"; 34; "sum(envoy_http_downstream_cx_active)"; "Ouvertes en ce moment."),
  fig("Adresses bannies"; pos(14; 0; 5; 5); "locale"; 34; "sum(fw_bouncer_banned_ips)"; "Dans les sets nftables de nuc1, liste communautaire comprise."),
  (low("Bouncer"; pos(19; 0; 5; 5); "none"; 34; 1; 1; "min(up{job=\"crowdsec-firewall-bouncer\"})";
    "Le pare-feu qui applique les bans. S'il ne joint plus CrowdSec, les bans restent jusqu'à leur expiration.")
    | .fieldConfig.defaults.mappings = [{type: "value", options: {"1": {text: "en marche"}, "0": {text: "arrêté"}}}]),

  line("Réponses des Gateways"; pos(0; 5; 24; 9); "reqps"; ""; [
    ["A", class("2|3"), "2xx et 3xx", accent], ["B", class("4"), "4xx", warn], ["C", class("5"), "5xx", bad]]),

  rank("Rejets par raison, 24 h"; pos(0; 14; 12; 8); "locale"; "sort_desc(round(topk(8, sum by (reason) (increase(hubble_drop_total[24h])))) > 0)"; "{{reason}}";
    "Paquets refusés dans le cluster, par les politiques réseau surtout. Les bans sont jetés plus tôt, sur l'hôte."),
  rank("Alertes CrowdSec par scénario, 24 h"; pos(12; 14; 12; 8); "locale"; "sort_desc(round(topk(8, sum by (reason) (increase(cs_alerts[24h])))) > 0)"; "{{reason}}";
    "Ce que CrowdSec a repéré dans nos journaux."),

  {type: "logs", title: "Dernières requêtes", datasource: logs, gridPos: pos(0; 22; 24; 12),
    options: {showTime: true, wrapLogMessage: false, sortOrder: "Descending", enableLogDetails: true},
    targets: [{refId: "A", datasource: logs, queryType: "instant",
      expr: "{namespace=\"kube-system\", container=\"cilium-envoy\"} \" HTTP/\""}]}
])
