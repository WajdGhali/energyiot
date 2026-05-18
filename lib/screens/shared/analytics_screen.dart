import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:energyiot/services/analytics_service.dart';
import 'package:energyiot/services/sync_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final AnalyticsService analyticsService = AnalyticsService();

  static const Color primary = Color(0xFF0057A3);
  static const Color dark = Color(0xFF0F3D63);
  static const Color bg = Color(0xFFF5F7FB);
  static const double gap = 16;

  double _maxValue(Map<String, double> data) {
    if (data.isEmpty) return 10;
    final max = data.values.reduce((a, b) => a > b ? a : b);
    if (max <= 0) return 10;
    return ((max * 1.2) / 10).ceil() * 10;
  }

  double _previousValue(Map<String, double> data) {
    final values = data.values.where((e) => e > 0).toList();
    if (values.length < 2) return 0;
    return values[values.length - 2];
  }

  double _variationPercent(double current, double previous) {
    if (previous == 0) return 0;
    return ((current - previous) / previous) * 100;
  }

  double _averagePositive(Map<String, double> data) {
    final values = data.values.where((e) => e > 0).toList();
    if (values.isEmpty) return 0;
    return values.reduce((a, b) => a + b) / values.length;
  }

  List<MapEntry<String, double>> _sortByNumericKey(Map<String, double> data) {
    final entries = data.entries.toList();
    entries.sort((a, b) {
      final aNum =
          double.tryParse(a.key.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
      final bNum =
          double.tryParse(b.key.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
      return aNum.compareTo(bNum);
    });
    return entries;
  }

  int calculateEnergyScore(AnalyticsData data) {
    int score = 100;

    if (data.averageVoltage > 250) score -= 20;
    if (data.averageVoltage > 0 && data.averageVoltage < 180) score -= 20;
    if (data.averageCurrent > 10) score -= 20;
    if (data.averagePower > 2000) score -= 20;
    if (data.averagePf > 0 && data.averagePf < 0.8) score -= 10;
    if (data.activeMeters < data.totalMeters) score -= 10;
    if (data.totalEnergyToday > 50) score -= 10;

    return score.clamp(0, 100);
  }

  Color scoreColor(int score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  String scoreLabel(int score) {
    if (score >= 80) return "Excellent";
    if (score >= 60) return "Moyen";
    return "Critique";
  }

  List<Map<String, dynamic>> generateAlerts(AnalyticsData data) {
    final alerts = <Map<String, dynamic>>[];

    if (data.averageVoltage > 250) {
      alerts.add({
        "title": "Surtension détectée",
        "message": "La tension moyenne est ${data.averageVoltage.toStringAsFixed(1)} V.",
        "time": "16:42",
        "level": "Critique",
        "icon": Icons.warning_amber_rounded,
        "color": Colors.red,
      });
    }

    if (data.averageVoltage > 0 && data.averageVoltage < 180) {
      alerts.add({
        "title": "Sous-tension détectée",
        "message": "La tension moyenne est ${data.averageVoltage.toStringAsFixed(1)} V.",
        "time": "16:42",
        "level": "Critique",
        "icon": Icons.flash_off,
        "color": Colors.red,
      });
    }

    if (data.averageCurrent > 10) {
      alerts.add({
        "title": "Courant élevé",
        "message": "Le courant moyen est ${data.averageCurrent.toStringAsFixed(2)} A.",
        "time": "16:41",
        "level": "Attention",
        "icon": Icons.warning_amber_rounded,
        "color": Colors.orange,
      });
    }

    if (data.averagePower > 2000) {
      alerts.add({
        "title": "Surcharge détectée",
        "message": "La puissance moyenne est ${data.averagePower.toStringAsFixed(1)} W.",
        "time": "16:41",
        "level": "Attention",
        "icon": Icons.power,
        "color": Colors.orange,
      });
    }

    if (data.averagePf > 0 && data.averagePf < 0.8) {
      alerts.add({
        "title": "Facteur de puissance faible",
        "message": "Le facteur de puissance moyen est ${data.averagePf.toStringAsFixed(2)}.",
        "time": "16:40",
        "level": "Attention",
        "icon": Icons.speed,
        "color": Colors.orange,
      });
    }

    if (data.totalEnergyToday > 0) {
      alerts.add({
        "title": "Consommation concentrée",
        "message": "Le compteur ${data.topMeterId} consomme une grande partie de l’énergie.",
        "time": "16:36",
        "level": "Info",
        "icon": Icons.trending_up,
        "color": Colors.blue,
      });
    }

    if (alerts.isEmpty) {
      alerts.add({
        "title": "Système normal",
        "message": "Aucune anomalie importante détectée.",
        "time": "16:36",
        "level": "Normal",
        "icon": Icons.check_circle,
        "color": Colors.green,
      });
    }

    return alerts;
  }

  List<String> generateRecommendations(AnalyticsData data) {
    final recs = <String>[];

    if (data.averageVoltage > 250) {
      recs.add("Vérifier l’installation électrique ou contacter un technicien à cause de la surtension.");
    }
    if (data.averageVoltage > 0 && data.averageVoltage < 180) {
      recs.add("Éviter l’utilisation des appareils sensibles pendant la sous-tension.");
    }
    if (data.averageCurrent > 10) {
      recs.add("Réduire l’utilisation des appareils énergivores pendant les heures de pointe.");
    }
    if (data.averagePf > 0 && data.averagePf < 0.8) {
      recs.add("Améliorer le facteur de puissance en installant des condensateurs.");
    }
    if (data.activeMeters < data.totalMeters) {
      recs.add("Surveiller régulièrement les compteurs inactifs.");
    }
    if (data.topMeterEnergy > data.totalEnergyToday * 0.6 &&
        data.totalEnergyToday > 0) {
      recs.add("Analyser le compteur ${data.topMeterId}, car il consomme plus que les autres.");
    }

    if (recs.isEmpty) {
      recs.add("La consommation est stable. Continuer la surveillance.");
      recs.add("Surveiller les périodes de forte consommation pour optimiser les coûts.");
      recs.add("Vérifier périodiquement l’état des compteurs connectés.");
      recs.add("Comparer la consommation quotidienne avec l’objectif énergétique.");
    }

    return recs;
  }

  Widget card({
    required Widget child,
    double? height,
    EdgeInsets padding = const EdgeInsets.all(18),
  }) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.10),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }

  Widget sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: dark, size: 22),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: dark,
          ),
        ),
      ],
    );
  }

  Widget topNetworkCard(AnalyticsData data) {
    final stable = data.activeMeters == data.totalMeters;

    return card(
      height: 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.green.withOpacity(.12),
                child: const Icon(Icons.verified, color: Colors.green, size: 30),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("État du réseau",
                        style: TextStyle(fontSize: 13, color: Colors.black87)),
                    const SizedBox(height: 5),
                    Text(
                      stable ? "Stable" : "Attention",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: stable ? Colors.green : Colors.orange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            "${data.activeMeters} / ${data.totalMeters}  compteurs actifs",
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),
          const Row(
            children: [
              Icon(Icons.circle, size: 11, color: Colors.green),
              SizedBox(width: 8),
              Text(
                "Dernière mise à jour :  16:42:35",
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget topWeatherCard() {
    return card(
      height: 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.wb_sunny, color: Colors.amber, size: 34),
              const Icon(Icons.cloud, color: Colors.blue, size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "Météo actuelle",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: Colors.black87),
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          "32°C",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: dark,
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Ciel dégagé",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          const Text(
            "Humidité : 68%   •   Vent : 14 km/h",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(Icons.energy_savings_leaf_outlined,
                    size: 16, color: Colors.green),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Impact modéré sur la consommation",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: Colors.green),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget topPredictionCard(AnalyticsData data) {
    final avg = _averagePositive(data.dailyTotals);
    final prediction = avg == 0 ? data.totalEnergyToday * 1.1 : avg * 1.1;

    return card(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.purple.withOpacity(.12),
            child:
                const Icon(Icons.calendar_month, color: Colors.purple, size: 28),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Prévision demain",
                    style: TextStyle(fontSize: 13, color: Colors.black87)),
                const SizedBox(height: 8),
                Text(
                  "${prediction.toStringAsFixed(2)} kWh",
                  style: const TextStyle(
                      fontSize: 23, fontWeight: FontWeight.bold, color: dark),
                ),
                const Text("Énergie estimée",
                    style: TextStyle(fontSize: 13, color: Colors.black54)),
                const Spacer(),
                Text(
                  "${(prediction * 0.3).toStringAsFixed(2)} DT",
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.bold, color: dark),
                ),
                const Text("Coût estimé",
                    style: TextStyle(fontSize: 13, color: Colors.black54)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget topGoalCard(AnalyticsData data) {
    const goal = 10.0;
    final progress = (data.totalEnergyToday / goal).clamp(0.0, 1.0);

    return card(
      height: 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.blue.withOpacity(.10),
                child:
                    const Icon(Icons.track_changes, color: Colors.blue, size: 32),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Objectif quotidien",
                        style: TextStyle(fontSize: 13, color: Colors.black87)),
                    const SizedBox(height: 8),
                    Text(
                      "${data.totalEnergyToday.toStringAsFixed(2)} / ${goal.toStringAsFixed(0)} kWh",
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: dark),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    color: Colors.blue,
                    backgroundColor: Colors.grey.withOpacity(.20),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text("${(progress * 100).toStringAsFixed(0)}%"),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            "Reste : ${(goal - data.totalEnergyToday).clamp(0, goal).toStringAsFixed(2)} kWh",
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget statMiniCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      height: 104,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.07),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withOpacity(.13),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.15,
                      color: Colors.black54,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget overviewStatsGrid(AnalyticsData data) {
    final previous = _previousValue(data.dailyTotals);
    final variation = _variationPercent(data.totalEnergyToday, previous);

    final stats = [
      statMiniCard(
        title: "Énergie aujourd’hui",
        value: "${data.totalEnergyToday.toStringAsFixed(1)} kWh",
        icon: Icons.bolt,
        color: Colors.orange,
      ),
      statMiniCard(
        title: "Coût estimé",
        value: "${(data.totalEnergyToday * .3).toStringAsFixed(2)} DT",
        icon: Icons.wallet,
        color: Colors.purple,
      ),
      statMiniCard(
        title: "Puissance moyenne",
        value: "${data.averagePower.toStringAsFixed(1)} W",
        icon: Icons.power,
        color: Colors.blue,
      ),
      statMiniCard(
        title: "Variation",
        value: "${variation >= 0 ? '+' : ''}${variation.toStringAsFixed(1)} %",
        icon: variation >= 0 ? Icons.trending_up : Icons.trending_down,
        color: variation >= 0 ? Colors.red : Colors.green,
      ),
      statMiniCard(
        title: "Courant moyen",
        value: "${data.averageCurrent.toStringAsFixed(1)} A",
        icon: Icons.cable,
        color: Colors.teal,
      ),
      statMiniCard(
        title: "Facteur puissance",
        value: data.averagePf == 0 ? "-" : data.averagePf.toStringAsFixed(2),
        icon: Icons.speed,
        color: Colors.redAccent,
      ),
      statMiniCard(
        title: "Compteurs actifs",
        value: "${data.activeMeters} / ${data.totalMeters}",
        icon: Icons.electric_meter,
        color: Colors.green,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        int count = 3;
        if (width < 520) {
          count = 1;
        } else if (width < 850) {
          count = 2;
        }

        return GridView.builder(
          itemCount: stats.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: count,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            mainAxisExtent: 104,
          ),
          itemBuilder: (_, index) => stats[index],
        );
      },
    );
  }

  Widget scoreCard(AnalyticsData data) {
    final score = calculateEnergyScore(data);
    final color = scoreColor(score);

    return card(
      height: 224,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Score énergétique",
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: dark),
          ),
          const Spacer(),
          Row(
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 12,
                        color: color,
                        backgroundColor: Colors.grey.withOpacity(.14),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "$score",
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                        Text(
                          scoreLabel(score),
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black87),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _LegendDot(
                        color: Colors.green,
                        label: "Excellent",
                        value: "80 - 100"),
                    SizedBox(height: 15),
                    _LegendDot(
                        color: Colors.orange, label: "Moyen", value: "60 - 79"),
                    SizedBox(height: 15),
                    _LegendDot(
                        color: Colors.red, label: "Critique", value: "0 - 59"),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget topMetersCard(AnalyticsData data) {
    final entries = data.consumptionByMeter.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = entries.take(3).toList();
    final total = entries.fold<double>(0, (sum, e) => sum + e.value);

    return card(
      height: 224,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Top 3 compteurs",
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: dark),
          ),
          const SizedBox(height: 14),
          if (top.isEmpty)
            const Expanded(
              child: Center(
                child: Text("Aucune donnée",
                    style: TextStyle(color: Colors.black54)),
              ),
            )
          else
            ...List.generate(top.length, (i) {
              final item = top[i];
              final percent = total == 0 ? 0.0 : item.value / total;
              final colors = [Colors.amber, Colors.blueGrey, Colors.orange];

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: colors[i].withOpacity(.20),
                      child: Text(
                        "${i + 1}",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: colors[i],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  "${item.value.toStringAsFixed(2)} kWh",
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black54),
                                ),
                              ),
                              Text(
                                "${(percent * 100).toStringAsFixed(0)}%",
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.black54),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: LinearProgressIndicator(
                              value: percent,
                              minHeight: 5,
                              color: Colors.green,
                              backgroundColor: Colors.grey.withOpacity(.20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget alertsCard(AnalyticsData data) {
    final alerts = generateAlerts(data);
    final critical = alerts.where((e) => e["level"] == "Critique").length;

    return card(
      height: 245,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                "Alertes récentes",
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: dark),
              ),
              const SizedBox(width: 10),
              CircleAvatar(
                radius: 10,
                backgroundColor: critical > 0 ? Colors.red : Colors.green,
                child: Text(
                  "${alerts.length}",
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const Spacer(),
              const Text("Voir tout",
                  style: TextStyle(fontSize: 12, color: primary)),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: alerts.take(4).length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: Colors.grey.withOpacity(.18)),
              itemBuilder: (_, i) {
                final a = alerts[i];
                return SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      Icon(a["icon"], color: a["color"], size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a["title"],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              a["message"],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(a["time"],
                          style: const TextStyle(
                              fontSize: 11, color: Colors.black45)),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: a["color"].withOpacity(.10),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          a["level"],
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: a["color"]),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget recommendationsCard(AnalyticsData data) {
    final recs = generateRecommendations(data);

    return card(
      height: 245,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.tips_and_updates_outlined, color: primary, size: 22),
              SizedBox(width: 10),
              Text(
                "Recommandations",
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: dark),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Column(
              children: recs.take(4).map((r) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle,
                          color: Colors.green, size: 16),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          r,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, height: 1.25),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const Text(
            "Voir toutes les recommandations",
            style: TextStyle(fontSize: 12, color: primary),
          ),
        ],
      ),
    );
  }

  Widget metersStatusCard(AnalyticsData data) {
    final meters = data.consumptionByMeter.keys.take(3).toList();

    return card(
      height: 245,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.settings_input_component_outlined,
                  color: primary, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Statut des compteurs",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold, color: dark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (meters.isEmpty)
            const Expanded(
              child: Center(
                child: Text("Aucun compteur",
                    style: TextStyle(color: Colors.black54)),
              ),
            )
          else
            Expanded(
              child: Column(
                children: meters.map((m) {
                  return Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.circle, color: Colors.green, size: 10),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            m,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          "Online",
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget activityCard(AnalyticsData data) {
    final items = [
      ["16:42", "Surtension détectée"],
      ["16:22", "Compteur ${data.topMeterId} synchronisé"],
      ["16:10", "Nouvelle alerte générée"],
      ["15:54", "Consommation élevée détectée"],
      ["15:30", "Données synchronisées"],
    ];

    return card(
      height: 245,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history, color: primary, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Activité récente",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold, color: dark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Expanded(
            child: Column(
              children: items.map((e) {
                return Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.access_time,
                          color: Colors.blueGrey, size: 15),
                      const SizedBox(width: 10),
                      Text(
                        e[0],
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          e[1],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget barChartCard(AnalyticsData data) {
    final entries = data.consumptionByMeter.entries.toList();

    return card(
      height: 285,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Consommation par compteur",
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: dark),
          ),
          const SizedBox(height: 6),
          const Text("kWh",
              style: TextStyle(fontSize: 12, color: Colors.black87)),
          Expanded(
            child: entries.isEmpty
                ? const Center(
                    child: Text("Aucune donnée",
                        style: TextStyle(color: Colors.black54)))
                : BarChart(
                    BarChartData(
                      maxY: _maxValue(data.consumptionByMeter),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (value) => FlLine(
                            color: Colors.grey.withOpacity(.12),
                            strokeWidth: 1),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(entries.length, (i) {
                        final colors = [
                          Colors.blue,
                          Colors.green,
                          Colors.amber,
                          Colors.purple,
                          Colors.orange
                        ];
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: entries[i].value,
                              width: 48,
                              color: colors[i % colors.length],
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ],
                        );
                      }),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) => Text(
                              value.toInt().toString(),
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) {
                              final i = value.toInt();
                              if (i < 0 || i >= entries.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  entries[i].key,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget heatmapCard(AnalyticsData data) {
    const hours = [
      "00",
      "02",
      "04",
      "06",
      "08",
      "10",
      "12",
      "14",
      "16",
      "18",
      "20",
      "22"
    ];

    final values = hours
        .map((h) => data.hourlyTotals[h] ??
            data.hourlyTotals[h.padLeft(2, '0')] ??
            0.0)
        .toList();

    final max = values.isEmpty
        ? 1.0
        : values.reduce((a, b) => a > b ? a : b).clamp(1.0, double.infinity);

    Color cellColor(double v) {
      final r = v / max;
      if (r >= .75) return Colors.red;
      if (r >= .50) return Colors.orange;
      if (r >= .25) return Colors.yellow.shade700;
      return Colors.green;
    }

    return card(
      height: 285,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Consommation horaire (aujourd’hui)",
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: dark),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Column(
              children: [
                Row(
                  children: hours
                      .map(
                        (h) => Expanded(
                          child: Center(
                            child: Text(
                              "${h}h",
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 24,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 12,
                      mainAxisSpacing: 2,
                      crossAxisSpacing: 2,
                    ),
                    itemBuilder: (_, i) {
                      final v = values[i % values.length];
                      final c = cellColor(v);
                      return Container(
                        decoration: BoxDecoration(
                          color: c.withOpacity(.72),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 12,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [
                        Colors.green,
                        Colors.yellow,
                        Colors.orange,
                        Colors.red
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Faible consommation",
                        style:
                            TextStyle(fontSize: 11, color: Colors.black54)),
                    Text("Forte consommation",
                        style:
                            TextStyle(fontSize: 11, color: Colors.black54)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget mapCard() {
    return card(
      height: 285,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Localisation des compteurs",
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: dark),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFEAF1F6), Color(0xFFF7F4EE)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  children: [
                    CustomPaint(size: Size.infinite, painter: _MapLinesPainter()),
                    const Positioned(
                        top: 38,
                        left: 180,
                        child: _MapPin(label: "CPT-001", color: Colors.green)),
                    const Positioned(
                        bottom: 60,
                        left: 78,
                        child: _MapPin(label: "CPT-002", color: Colors.blue)),
                    const Positioned(
                        bottom: 68,
                        right: 96,
                        child: _MapPin(label: "CPT-003", color: Colors.amber)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget lineChartCard({
    required String title,
    required Map<String, double> data,
    required List<String> fixedOrder,
    required String Function(String key) labelBuilder,
    double height = 340,
  }) {
    final entries = fixedOrder.isEmpty
        ? _sortByNumericKey(data)
        : fixedOrder
            .where((key) => data.containsKey(key))
            .map((key) => MapEntry(key, data[key]!))
            .toList();

    if (entries.isEmpty) {
      return card(
        height: height,
        child: Center(
          child: Text(
            "Aucune donnée disponible pour $title",
            style: const TextStyle(color: Colors.black54),
          ),
        ),
      );
    }

    final spots =
        List.generate(entries.length, (i) => FlSpot(i.toDouble(), entries[i].value));
    final maxX = spots.length > 1 ? (spots.length - 1).toDouble() : 1.0;

    return card(
      height: height,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: dark),
          ),
          const SizedBox(height: 15),
          Expanded(
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: maxX,
                minY: 0,
                maxY: _maxValue(Map.fromEntries(entries)),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.withOpacity(.13),
                    strokeWidth: 1,
                  ),
                  getDrawingVerticalLine: (value) => FlLine(
                    color: Colors.grey.withOpacity(.09),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 35,
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= entries.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            labelBuilder(entries[i].key),
                            style: const TextStyle(fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    barWidth: 3,
                    color: primary,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          primary.withOpacity(.22),
                          primary.withOpacity(.03)
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String monthLabel(String key) {
    const months = {
      "01": "Jan",
      "02": "Fév",
      "03": "Mar",
      "04": "Avr",
      "05": "Mai",
      "06": "Juin",
      "07": "Juil",
      "08": "Août",
      "09": "Sep",
      "10": "Oct",
      "11": "Nov",
      "12": "Déc",
    };
    return months[key] ?? key;
  }

  Widget desktopLayout(AnalyticsData data, BuildContext context) {
    const dayOrder = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
    const monthOrder = [
      "01",
      "02",
      "03",
      "04",
      "05",
      "06",
      "07",
      "08",
      "09",
      "10",
      "11",
      "12"
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                "Analytics",
                style: TextStyle(
                    fontSize: 30, fontWeight: FontWeight.bold, color: dark),
              ),
            ),
            buildSyncButton(context),
          ],
        ),
        const SizedBox(height: gap),
        Row(
          children: [
            Expanded(child: topNetworkCard(data)),
            const SizedBox(width: gap),
            Expanded(child: topWeatherCard()),
            const SizedBox(width: gap),
            Expanded(child: topPredictionCard(data)),
            const SizedBox(width: gap),
            Expanded(child: topGoalCard(data)),
          ],
        ),
        const SizedBox(height: 18),
        sectionTitle("Vue générale", Icons.grid_view_outlined),
        const SizedBox(height: 14),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 7, child: overviewStatsGrid(data)),
            const SizedBox(width: gap),
            Expanded(flex: 3, child: scoreCard(data)),
          ],
        ),
        const SizedBox(height: gap),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 7, child: topMetersCard(data)),
            const SizedBox(width: gap),
            const Expanded(flex: 3, child: SizedBox()),
          ],
        ),

        const SizedBox(height: gap),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 5, child: alertsCard(data)),
            const SizedBox(width: gap),
            Expanded(flex: 4, child: recommendationsCard(data)),
            const SizedBox(width: gap),
            Expanded(flex: 3, child: metersStatusCard(data)),
            const SizedBox(width: gap),
            Expanded(flex: 3, child: activityCard(data)),
          ],
        ),
        const SizedBox(height: gap),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 4, child: barChartCard(data)),
            const SizedBox(width: gap),
            Expanded(flex: 5, child: heatmapCard(data)),
            const SizedBox(width: gap),
            Expanded(flex: 4, child: mapCard()),
          ],
        ),
        const SizedBox(height: gap),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: lineChartCard(
                title: "Consommation hebdomadaire",
                data: data.dailyTotals,
                fixedOrder: dayOrder,
                labelBuilder: (key) => key,
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: lineChartCard(
                title: "Consommation mensuelle",
                data: data.monthlyTotals,
                fixedOrder: monthOrder,
                labelBuilder: monthLabel,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget mobileLayout(AnalyticsData data, BuildContext context) {
    const dayOrder = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
    const monthOrder = [
      "01",
      "02",
      "03",
      "04",
      "05",
      "06",
      "07",
      "08",
      "09",
      "10",
      "11",
      "12"
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Analytics",
          style: TextStyle(
              fontSize: 26, fontWeight: FontWeight.bold, color: dark),
        ),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: buildSyncButton(context)),
        const SizedBox(height: gap),
        topNetworkCard(data),
        const SizedBox(height: gap),
        topWeatherCard(),
        const SizedBox(height: gap),
        topPredictionCard(data),
        const SizedBox(height: gap),
        topGoalCard(data),
        const SizedBox(height: gap),
        sectionTitle("Vue générale", Icons.grid_view_outlined),
        const SizedBox(height: 12),
        overviewStatsGrid(data),
        const SizedBox(height: gap),
        scoreCard(data),
        const SizedBox(height: gap),
        topMetersCard(data),
        const SizedBox(height: gap),
        alertsCard(data),
        const SizedBox(height: gap),
        recommendationsCard(data),
        const SizedBox(height: gap),
        metersStatusCard(data),
        const SizedBox(height: gap),
        activityCard(data),
        const SizedBox(height: gap),
        barChartCard(data),
        const SizedBox(height: gap),
        heatmapCard(data),
        const SizedBox(height: gap),
        mapCard(),
        const SizedBox(height: gap),
        lineChartCard(
          title: "Consommation hebdomadaire",
          data: data.dailyTotals,
          fixedOrder: dayOrder,
          labelBuilder: (key) => key,
        ),
        const SizedBox(height: gap),
        lineChartCard(
          title: "Consommation mensuelle",
          data: data.monthlyTotals,
          fixedOrder: monthOrder,
          labelBuilder: monthLabel,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1250;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: StreamBuilder<AnalyticsData>(
          stream: analyticsService.getAnalytics(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  "Erreur: ${snapshot.error}",
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            final data = snapshot.data ?? AnalyticsData.empty();

            return SingleChildScrollView(
              padding: EdgeInsets.all(isDesktop ? 18 : 14),
              child:
                  isDesktop ? desktopLayout(data, context) : mobileLayout(data, context),
            );
          },
        ),
      ),
    );
  }

  Widget buildSyncButton(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () async {
        await SyncService().syncMeters();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Synchronisation terminée")),
        );
      },
      icon: const Icon(Icons.sync, size: 18),
      label: const Text("Sync Firestore"),
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 3,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final String value;

  const _LegendDot({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.circle, color: color, size: 9),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style:
                      const TextStyle(fontSize: 12, color: Colors.black87)),
              Text(value,
                  style:
                      const TextStyle(fontSize: 11, color: Colors.black54)),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapPin extends StatelessWidget {
  final String label;
  final Color color;

  const _MapPin({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.location_on, color: color, size: 34),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.90),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style:
                const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class _MapLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = Colors.white.withOpacity(.85)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final smallRoadPaint = Paint()
      ..color = Colors.white.withOpacity(.55)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    for (double x = -size.width; x < size.width * 2; x += 42) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        smallRoadPaint,
      );
    }

    for (double y = 20; y < size.height; y += 34) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y + 20),
        smallRoadPaint,
      );
    }

    final path1 = Path()
      ..moveTo(0, size.height * .25)
      ..cubicTo(
        size.width * .25,
        size.height * .16,
        size.width * .45,
        size.height * .42,
        size.width,
        size.height * .25,
      );

    final path2 = Path()
      ..moveTo(size.width * .15, size.height)
      ..cubicTo(
        size.width * .30,
        size.height * .70,
        size.width * .60,
        size.height * .78,
        size.width * .85,
        0,
      );

    canvas.drawPath(path1, roadPaint);
    canvas.drawPath(path2, roadPaint);

    final riverPaint = Paint()
      ..color = Colors.lightBlue.withOpacity(.25)
      ..strokeWidth = 9
      ..style = PaintingStyle.stroke;

    final river = Path()
      ..moveTo(size.width * .78, 0)
      ..cubicTo(
        size.width * .70,
        size.height * .30,
        size.width * .88,
        size.height * .55,
        size.width,
        size.height * .72,
      );

    canvas.drawPath(river, riverPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}