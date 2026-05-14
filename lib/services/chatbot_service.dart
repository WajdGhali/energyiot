import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';

class ChatbotService {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final DatabaseReference realtimeDb = FirebaseDatabase.instance.ref();

  Future<String> getResponse(String message) async {
    final text = _normalize(message);
    final bool english = _isEnglish(text);

    /// =========================
    /// GENERAL WITHOUT FIREBASE
    /// =========================
    if (_containsAny(text, [
      "hi",
      "hello",
      "hey",
      "good morning",
      "good evening",
      "bonjour",
      "salut",
      "bonsoir",
    ])) {
      return english
          ? "Hello 👋 I am your STEG energy assistant. You can ask me about meters, alerts, consumption, analytics, predictions and work orders."
          : "Bonjour 👋 Je suis votre assistant énergétique STEG. Vous pouvez me poser des questions sur les compteurs, les alertes, la consommation, les analyses, les prédictions et les work orders.";
    }

    if (_containsAny(text, [
      "thanks",
      "thank you",
      "merci",
    ])) {
      return english ? "You're welcome 😊" : "Avec plaisir 😊";
    }

    if (_containsAny(text, [
      "who are you",
      "qui es tu",
      "qui es-tu",
      "tu es qui",
    ])) {
      return english
          ? "I am an intelligent energy assistant integrated into the STEG monitoring platform."
          : "Je suis un assistant énergétique intelligent intégré dans la plateforme STEG.";
    }

    try {
      /// =========================
      /// FIREBASE DATA
      /// =========================
      final analytics = await _getAnalyticsFromFirestore();
      final analyticsDocs = await _getAnalyticsDocsFromFirestore();

      Map<String, dynamic> meters = await _getMetersFromRealtimeDatabase();

      if (meters.isEmpty) {
        meters = await _getMetersFromFirestore();
      }

      final workOrders = await _getWorkOrdersFromFirestore();

      /// =========================
      /// HELP
      /// =========================
      if (_containsAny(text, [
        "how can i view alerts",
        "how to view alerts",
        "comment voir les alertes",
        "voir les alertes",
      ])) {
        return english
            ? "To view alerts, open the main menu and go to the Alerts screen."
            : "Pour voir les alertes, ouvrez le menu principal puis cliquez sur l’interface Alertes.";
      }

      if (_containsAny(text, [
        "how can i add a meter",
        "how to add a meter",
        "comment ajouter un compteur",
        "ajouter un compteur",
      ])) {
        return english
            ? "To add a meter, log in as an administrator, open the Meters screen, then click the Add Meter button."
            : "Pour ajouter un compteur, connectez-vous comme administrateur, ouvrez l’interface Compteurs puis cliquez sur le bouton Ajouter compteur.";
      }

      if (_containsAny(text, [
        "how can i view analytics",
        "how to view analytics",
        "comment afficher les analyses",
        "afficher les analyses",
        "voir les analyses",
      ])) {
        return english
            ? "To view analytics, open the main menu and go to the Analytics screen."
            : "Pour afficher les analyses, ouvrez le menu principal puis cliquez sur l’interface Analyses.";
      }

      if (_containsAny(text, [
        "how does the system work",
        "comment fonctionne le systeme",
        "comment fonctionne le système",
        "fonctionnement du systeme",
      ])) {
        return english
            ? "The system collects meter data from Realtime Database, stores work orders in Firestore, analyzes energy consumption and helps detect alerts."
            : "Le système collecte les données des compteurs depuis Realtime Database, stocke les work orders dans Firestore, analyse la consommation et aide à détecter les alertes.";
      }

      /// =========================
      /// WORK ORDERS / MAINTENANCE
      /// =========================
      if (_containsAny(text, [
        "are there any maintenance tasks",
        "maintenance tasks",
        "pending maintenance",
        "show work orders",
        "work orders",
        "maintenance en attente",
        "afficher les work orders",
        "taches de maintenance",
        "tâches de maintenance",
      ])) {
        if (workOrders.isEmpty) {
          return english
              ? "There are no work orders currently registered."
              : "Aucun work order n’est enregistré actuellement.";
        }

        int pending = 0;
        int completed = 0;

        for (final order in workOrders) {
          final status = _normalize(order["status"].toString());

          if (_isCompletedStatus(status)) {
            completed++;
          } else {
            pending++;
          }
        }

        return english
            ? "There are ${workOrders.length} work orders: $pending pending and $completed completed."
            : "Le système contient ${workOrders.length} work orders : $pending en attente et $completed terminés.";
      }

      if (_containsAny(text, [
        "which meters need maintenance",
        "meters need maintenance",
        "compteurs necessitent une maintenance",
        "compteurs nécessitent une maintenance",
        "maintenance compteur",
      ])) {
        final result = <String>{};

        meters.forEach((meterId, meterData) {
          final meter = _asMap(meterData);
          final status = _meterStatus(meter);
          final alerts = _meterAlerts(meter);

          if (_isInactiveStatus(status) || alerts.isNotEmpty) {
            result.add(meterId);
          }
        });

        for (final order in workOrders) {
          final status = _normalize(order["status"].toString());
          final meterId = order["meterId"]?.toString();

          if (meterId != null &&
              meterId.isNotEmpty &&
              !_isCompletedStatus(status)) {
            result.add(meterId);
          }
        }

        if (result.isEmpty) {
          return english
              ? "No meter currently needs maintenance."
              : "Aucun compteur ne nécessite une maintenance actuellement.";
        }

        return english
            ? "Meters that need maintenance: ${result.join(', ')}."
            : "Les compteurs qui nécessitent une maintenance sont : ${result.join(', ')}.";
      }

      /// =========================
      /// METERS
      /// =========================
      if (_containsAny(text, [
        "how many meters exist",
        "how many meters are there",
        "number of meters",
        "total meters",
        "combien de compteurs existent",
        "nombre de compteurs",
        "total compteurs",
        "combien de compteurs",
      ])) {
        return english
            ? "The system contains ${meters.length} meters."
            : "Le système contient ${meters.length} compteurs.";
      }

      if (_containsAny(text, [
        "how many meters are active",
        "show active meters",
        "active meters",
        "active meter",
        "combien de compteurs actifs",
        "afficher les compteurs actifs",
        "compteurs actifs",
        "actifs",
      ])) {
        final activeMeters = _activeMeterIds(meters);

        if (activeMeters.isEmpty) {
          return english
              ? "No active meters were found."
              : "Aucun compteur actif n’est trouvé actuellement.";
        }

        return english
            ? "${activeMeters.length} meters are active: ${activeMeters.join(', ')}."
            : "${activeMeters.length} compteurs sont actifs : ${activeMeters.join(', ')}.";
      }

      if (_containsAny(text, [
        "which meter is offline",
        "show inactive meters",
        "inactive meters",
        "offline meters",
        "offline",
        "quel compteur est hors ligne",
        "afficher les compteurs inactifs",
        "compteurs inactifs",
        "hors ligne",
        "inactifs",
      ])) {
        final inactiveMeters = _inactiveMeterIds(meters);

        if (inactiveMeters.isEmpty) {
          return english
              ? "No offline meters were detected."
              : "Aucun compteur hors ligne n’est détecté actuellement.";
        }

        return english
            ? "${inactiveMeters.length} meters are offline: ${inactiveMeters.join(', ')}."
            : "${inactiveMeters.length} compteurs sont hors ligne : ${inactiveMeters.join(', ')}.";
      }

      if (_containsAny(text, [
        "what is the status of meter",
        "status of meter",
        "meter status",
        "etat du compteur",
        "état du compteur",
      ])) {
        final meterId = _extractMeterId(message);

        if (meterId == null) {
          return english
              ? "Please specify the meter ID, for example: CPT-001."
              : "Veuillez préciser l’identifiant du compteur, par exemple : CPT-001.";
        }

        final meter = meters[meterId];

        if (meter == null) {
          return english
              ? "Meter $meterId does not exist in the system."
              : "Le compteur $meterId n’existe pas dans le système.";
        }

        final status = _meterStatus(_asMap(meter));

        return english
            ? "The status of meter $meterId is: ${status.isEmpty ? 'unknown' : status}."
            : "L’état du compteur $meterId est : ${status.isEmpty ? 'inconnu' : status}.";
      }

      /// =========================
      /// ALERTS
      /// =========================
      if (_containsAny(text, [
        "are there any critical alerts",
        "show critical alerts",
        "critical alerts",
        "critical alert",
        "alertes critiques",
        "alerte critique",
        "afficher les alertes critiques",
        "y a t il des alertes critiques",
        "critique",
      ])) {
        final criticalMeters = _criticalAlertMeters(meters, workOrders);

        if (criticalMeters.isEmpty) {
          return english
              ? "No critical alerts are currently detected."
              : "Aucune alerte critique n’est détectée actuellement.";
        }

        return english
            ? "Critical alerts detected on meters: ${criticalMeters.join(', ')}."
            : "Alertes critiques détectées sur les compteurs : ${criticalMeters.join(', ')}.";
      }

      if (_containsAny(text, [
        "are the alerts resolved",
        "how many open alerts",
        "open alerts",
        "resolved alerts",
        "alertes ouvertes",
        "combien d alertes ouvertes",
        "alertes non resolues",
        "alertes resolues",
        "alertes résolues",
      ])) {
        final status = _alertsStatus(meters, workOrders);

        return english
            ? "The system contains ${status["open"]} open alerts and ${status["resolved"]} resolved alerts."
            : "Le système contient ${status["open"]} alertes ouvertes et ${status["resolved"]} alertes résolues.";
      }

      if (_containsAny(text, [
        "which meter has the most alerts",
        "meter has the most alerts",
        "quel compteur a le plus d alertes",
        "compteur avec plus d alertes",
        "plus d alertes",
      ])) {
        final top = _topMeterByAlerts(meters, workOrders);

        if (top.key == "N/A" || top.value == 0) {
          return english
              ? "No meter currently has alerts."
              : "Aucun compteur ne contient des alertes actuellement.";
        }

        return english
            ? "Meter ${top.key} has the most alerts with ${top.value} alerts."
            : "Le compteur ${top.key} possède le plus d’alertes avec ${top.value} alertes.";
      }

      if (_containsAny(text, [
        "are there any electrical anomalies",
        "electrical anomalies",
        "anomalies electriques",
        "anomalies électriques",
        "existe t il des anomalies electriques",
      ])) {
        final totalAlerts = _totalAlerts(meters, workOrders, analytics);

        if (totalAlerts > 0) {
          return english
              ? "Yes, electrical anomalies may exist because the system contains $totalAlerts alerts."
              : "Oui, des anomalies électriques peuvent être présentes car le système contient $totalAlerts alertes.";
        }

        return english
            ? "No electrical anomaly is currently detected."
            : "Aucune anomalie électrique n’est détectée actuellement.";
      }

      if (_containsAny(text, [
        "new alerts",
        "how many alerts are there",
        "how many alerts",
        "number of alerts",
        "alerts",
        "alert",
        "combien y a t il d alertes",
        "nombre d alertes",
        "combien d alertes",
        "alertes",
        "alerte",
      ])) {
        final totalAlerts = _totalAlerts(meters, workOrders, analytics);

        return english
            ? "There are currently $totalAlerts alerts in the system."
            : "Il existe actuellement $totalAlerts alertes dans le système.";
      }

      /// =========================
      /// CONSUMPTION
      /// =========================
      if (_containsAny(text, [
        "what is the total consumption",
        "total consumption",
        "consumption today",
        "today consumption",
        "consommation totale",
        "quelle est la consommation totale",
        "consommation aujourd hui",
        "consommation aujourd’hui",
      ])) {
        final total = _totalDailyConsumption(meters, analytics);

        return english
            ? "Today's total consumption is ${total.toStringAsFixed(2)} kWh."
            : "La consommation totale aujourd’hui est de ${total.toStringAsFixed(2)} kWh.";
      }

      if (_containsAny(text, [
        "weekly consumption",
        "consommation hebdomadaire",
        "hebdomadaire",
      ])) {
        final total = _totalWeeklyConsumption(meters, analytics);

        return english
            ? "The total weekly consumption is ${total.toStringAsFixed(2)} kWh."
            : "La consommation hebdomadaire totale est de ${total.toStringAsFixed(2)} kWh.";
      }

      if (_containsAny(text, [
        "monthly consumption",
        "consumption last month",
        "consommation mensuelle",
        "mensuelle",
        "consommation du mois",
        "consommation du mois dernier",
      ])) {
        final fromMeters = _totalMonthlyConsumption(meters, analytics);
        final fromAnalytics = _analyticsMonthlyConsumption(analyticsDocs);

        final total = fromMeters > 0 ? fromMeters : fromAnalytics;

        return english
            ? "The monthly consumption is ${total.toStringAsFixed(2)} kWh."
            : "La consommation mensuelle est de ${total.toStringAsFixed(2)} kWh.";
      }

      if (_containsAny(text, [
        "which meter consumes the most",
        "highest meter in consumption",
        "meter consumes the most",
        "most consuming meter",
        "quel compteur consomme le plus",
        "compteur consomme le plus",
        "plus consommateur",
      ])) {
        final top = _topMeterByConsumption(meters, analytics);

        return english
            ? "Meter ${top.key} consumes the most with ${top.value.toStringAsFixed(2)} kWh."
            : "Le compteur ${top.key} consomme le plus avec ${top.value.toStringAsFixed(2)} kWh.";
      }

      if (_containsAny(text, [
        "which meter consumes the least",
        "meter consumes the least",
        "least consuming meter",
        "quel compteur consomme le moins",
        "compteur consomme le moins",
        "moins consommateur",
      ])) {
        final min = _minMeterByConsumption(meters);

        if (min.key == "N/A") {
          return english
              ? "No consumption data is available."
              : "Aucune donnée de consommation n’est disponible.";
        }

        return english
            ? "Meter ${min.key} consumes the least with ${min.value.toStringAsFixed(2)} kWh."
            : "Le compteur ${min.key} consomme le moins avec ${min.value.toStringAsFixed(2)} kWh.";
      }

      if (_containsAny(text, [
        "show the average consumption",
        "average consumption",
        "consommation moyenne",
        "moyenne de consommation",
      ])) {
        final avg = _averageConsumption(meters);

        return english
            ? "The average consumption is ${avg.toStringAsFixed(2)} kWh."
            : "La consommation moyenne est de ${avg.toStringAsFixed(2)} kWh.";
      }

      /// =========================
      /// POWER
      /// =========================
      if (_containsAny(text, [
        "what is the current power",
        "current power",
        "puissance actuelle",
        "quelle est la puissance actuelle",
      ])) {
        final power = _totalPower(meters, analytics);

        return english
            ? "The current total power is ${power.toStringAsFixed(2)} W."
            : "La puissance actuelle totale est de ${power.toStringAsFixed(2)} W.";
      }

      if (_containsAny(text, [
        "average power",
        "puissance moyenne",
        "moyenne puissance",
      ])) {
        final avg = _averagePower(meters, analytics);

        return english
            ? "The average power is ${avg.toStringAsFixed(2)} W."
            : "La puissance moyenne actuelle est de ${avg.toStringAsFixed(2)} W.";
      }

      if (_containsAny(text, [
        "which meter has the highest power",
        "highest power",
        "plus grande puissance",
        "compteur a la plus grande puissance",
        "puissance maximale",
      ])) {
        final top = _topMeterByPower(meters);

        return english
            ? "Meter ${top.key} has the highest power with ${top.value.toStringAsFixed(2)} W."
            : "Le compteur ${top.key} a la plus grande puissance avec ${top.value.toStringAsFixed(2)} W.";
      }

      if (_containsAny(text, [
        "show electrical overloads",
        "detect an overload",
        "overload",
        "surcharge",
        "surcharges electriques",
        "detecter une surcharge",
      ])) {
        final overloadedMeters = <String>[];

        meters.forEach((meterId, meterData) {
          final meter = _asMap(meterData);
          final latest = _meterLatest(meter);
          final power = _toDouble(latest["power"]);

          if (power > 3000) {
            overloadedMeters.add(meterId);
          }
        });

        if (overloadedMeters.isEmpty) {
          return english
              ? "No electrical overload is currently detected."
              : "Aucune surcharge électrique n’est détectée actuellement.";
        }

        return english
            ? "Overload detected on meters: ${overloadedMeters.join(', ')}."
            : "Surcharge détectée sur les compteurs : ${overloadedMeters.join(', ')}.";
      }

      /// =========================
      /// ANOMALIES / SECURITY
      /// =========================
      if (_containsAny(text, [
        "is there an overvoltage",
        "overvoltage",
        "surtension",
        "y a t il une surtension",
      ])) {
        final result = <String>[];

        meters.forEach((meterId, meterData) {
          final meter = _asMap(meterData);
          final latest = _meterLatest(meter);
          final voltage = _toDouble(latest["voltage"]);

          if (voltage > 240) {
            result.add(meterId);
          }
        });

        if (result.isEmpty) {
          return english
              ? "No overvoltage is currently detected."
              : "Aucune surtension n’est détectée actuellement.";
        }

        return english
            ? "Overvoltage detected on meters: ${result.join(', ')}."
            : "Surtension détectée sur les compteurs : ${result.join(', ')}.";
      }

      if (_containsAny(text, [
        "is a meter defective",
        "meter defective",
        "compteur defectueux",
        "compteur défectueux",
        "un compteur est il defectueux",
      ])) {
        final inactiveMeters = _inactiveMeterIds(meters);

        if (inactiveMeters.isEmpty) {
          return english
              ? "No defective meter is currently detected."
              : "Aucun compteur défectueux n’est détecté actuellement.";
        }

        return english
            ? "Meters to check: ${inactiveMeters.join(', ')}."
            : "Les compteurs à vérifier sont : ${inactiveMeters.join(', ')}.";
      }

      if (_containsAny(text, [
        "is there an anomaly",
        "detect abnormal consumption",
        "abnormal consumption",
        "y a t il une anomalie",
        "anomalie",
        "detecter une consommation anormale",
        "consommation anormale",
      ])) {
        final totalAlerts = _totalAlerts(meters, workOrders, analytics);

        if (totalAlerts > 0) {
          return english
              ? "Yes, one or more anomalies are detected. The system contains $totalAlerts alerts."
              : "Oui, une ou plusieurs anomalies sont détectées. Le système contient $totalAlerts alertes.";
        }

        return english
            ? "No anomaly is currently detected."
            : "Aucune anomalie n’est détectée actuellement.";
      }

      if (_containsAny(text, [
        "is there an electrical risk",
        "electrical risk",
        "is the system secure",
        "system secure",
        "risque electrique",
        "risque électrique",
        "systeme securise",
        "système sécurisé",
      ])) {
        final totalAlerts = _totalAlerts(meters, workOrders, analytics);

        if (totalAlerts > 0) {
          return english
              ? "A potential electrical risk exists because $totalAlerts alerts are detected. It is recommended to check the concerned meters."
              : "Un risque électrique potentiel existe car $totalAlerts alertes sont détectées. Il est recommandé de vérifier les compteurs concernés.";
        }

        return english
            ? "The system seems secure. No critical alert is currently detected."
            : "Le système semble sécurisé actuellement. Aucune alerte critique n’est détectée.";
      }

      /// =========================
      /// PREDICTION / TRENDS
      /// =========================
      if (_containsAny(text, [
        "forecast for tomorrow",
        "what will the consumption be tomorrow",
        "predicted energy consumption tomorrow",
        "predict the consumption",
        "tomorrow",
        "prevision demain",
        "prévision demain",
        "quelle sera la consommation demain",
        "demain",
        "prediction",
        "prédire",
        "predire",
      ])) {
        final meterId = _extractMeterId(message);

        if (meterId != null && meters.containsKey(meterId)) {
          final meter = _asMap(meters[meterId]);
          final today = _meterDailyEnergy(meter);
          final prediction = today * 1.05;

          return english
              ? "The predicted consumption for meter $meterId tomorrow is ${prediction.toStringAsFixed(2)} kWh."
              : "La consommation prédite demain pour le compteur $meterId est de ${prediction.toStringAsFixed(2)} kWh.";
        }

        final prediction = _predictedConsumption(meters, analytics);

        return english
            ? "The predicted consumption for tomorrow is ${prediction.toStringAsFixed(2)} kWh."
            : "La consommation prédite pour demain est de ${prediction.toStringAsFixed(2)} kWh.";
      }

      if (_containsAny(text, [
        "will consumption increase",
        "is consumption increasing",
        "consumption increasing",
        "consommation augmente",
        "consommation augmente t elle",
        "va augmenter",
        "augmenter",
      ])) {
        final today = _totalDailyConsumption(meters, analytics);
        final prediction = _predictedConsumption(meters, analytics);

        if (prediction > today) {
          return english
              ? "Yes, consumption may increase. Today: ${today.toStringAsFixed(2)} kWh, forecast: ${prediction.toStringAsFixed(2)} kWh."
              : "Oui, la consommation risque d’augmenter. Aujourd’hui : ${today.toStringAsFixed(2)} kWh, prévision : ${prediction.toStringAsFixed(2)} kWh.";
        }

        return english
            ? "No, consumption does not seem to increase. Today: ${today.toStringAsFixed(2)} kWh, forecast: ${prediction.toStringAsFixed(2)} kWh."
            : "Non, la consommation ne semble pas augmenter. Aujourd’hui : ${today.toStringAsFixed(2)} kWh, prévision : ${prediction.toStringAsFixed(2)} kWh.";
      }

      if (_containsAny(text, [
        "is consumption decreasing",
        "consumption decreasing",
        "consommation diminue",
        "diminue",
      ])) {
        final today = _totalDailyConsumption(meters, analytics);
        final prediction = _predictedConsumption(meters, analytics);

        if (prediction < today) {
          return english
              ? "Yes, consumption seems to decrease according to the prediction."
              : "Oui, la consommation semble diminuer selon les prévisions.";
        }

        return english
            ? "No, consumption does not seem to decrease currently."
            : "Non, la consommation ne semble pas diminuer actuellement.";
      }

      if (_containsAny(text, [
        "show the energy trend",
        "energy trend",
        "weekly evolution",
        "evolution hebdomadaire",
        "évolution hebdomadaire",
        "tendance energetique",
        "afficher la tendance",
      ])) {
        final weekly = _totalWeeklyConsumption(meters, analytics);
        final monthly = _totalMonthlyConsumption(meters, analytics);

        return english
            ? "Energy trend: weekly consumption = ${weekly.toStringAsFixed(2)} kWh, monthly consumption = ${monthly.toStringAsFixed(2)} kWh."
            : "Tendance énergétique : consommation hebdomadaire = ${weekly.toStringAsFixed(2)} kWh, consommation mensuelle = ${monthly.toStringAsFixed(2)} kWh.";
      }

      /// =========================
      /// REGIONS
      /// =========================
      if (_containsAny(text, [
        "which region consumes the most",
        "quelle region consomme le plus",
        "région consomme le plus",
        "region consomme le plus",
      ])) {
        final regions = _calculateRegionConsumption(meters);

        if (regions.isEmpty) {
          return english
              ? "No regional data is available."
              : "Aucune donnée régionale disponible.";
        }

        final sorted = regions.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return english
            ? "The region ${sorted.first.key} consumes the most with ${sorted.first.value.toStringAsFixed(2)} kWh."
            : "La région ${sorted.first.key} consomme le plus avec ${sorted.first.value.toStringAsFixed(2)} kWh.";
      }

      if (_containsAny(text, [
        "show meters in sousse",
        "meters in sousse",
        "compteurs de sousse",
        "afficher les compteurs de sousse",
      ])) {
        final result = _metersByRegion(meters, "sousse");

        if (result.isEmpty) {
          return english
              ? "No meters were found in Sousse."
              : "Aucun compteur trouvé dans la région Sousse.";
        }

        return english
            ? "Meters in Sousse: ${result.join(', ')}."
            : "Les compteurs de Sousse sont : ${result.join(', ')}.";
      }

      if (_containsAny(text, [
        "how many meters are in tunis",
        "meters in tunis",
        "compteurs a tunis",
        "compteurs à tunis",
        "combien de compteurs a tunis",
      ])) {
        final result = _metersByRegion(meters, "tunis");

        return english
            ? "There are ${result.length} meters in Tunis: ${result.join(', ')}."
            : "Il existe ${result.length} compteurs à Tunis : ${result.join(', ')}.";
      }

      if (_containsAny(text, [
        "compare tunis and sfax",
        "comparer tunis et sfax",
        "tunis et sfax",
      ])) {
        final regions = _calculateRegionConsumption(meters);

        final tunis = _regionValue(regions, "tunis");
        final sfax = _regionValue(regions, "sfax");

        return english
            ? "Energy comparison: Tunis = ${tunis.toStringAsFixed(2)} kWh, Sfax = ${sfax.toStringAsFixed(2)} kWh."
            : "Comparaison énergétique : Tunis = ${tunis.toStringAsFixed(2)} kWh, Sfax = ${sfax.toStringAsFixed(2)} kWh.";
      }

      /// =========================
      /// STATISTICS
      /// =========================
      if (_containsAny(text, [
        "show energy statistics",
        "energy statistics",
        "statistics",
        "statistiques energetiques",
        "statistiques énergétiques",
        "afficher les statistiques",
        "statistiques",
      ])) {
        final totalMeters = meters.length;
        final activeMeters = _activeMeterIds(meters).length;
        final totalConsumption = _totalDailyConsumption(meters, analytics);
        final avgPower = _averagePower(meters, analytics);
        final totalAlerts = _totalAlerts(meters, workOrders, analytics);

        return english
            ? "Energy statistics:\n"
                "- Meters: $totalMeters\n"
                "- Active meters: $activeMeters\n"
                "- Consumption today: ${totalConsumption.toStringAsFixed(2)} kWh\n"
                "- Average power: ${avgPower.toStringAsFixed(2)} W\n"
                "- Alerts: $totalAlerts"
            : "Statistiques énergétiques :\n"
                "- Nombre de compteurs : $totalMeters\n"
                "- Compteurs actifs : $activeMeters\n"
                "- Consommation aujourd’hui : ${totalConsumption.toStringAsFixed(2)} kWh\n"
                "- Puissance moyenne : ${avgPower.toStringAsFixed(2)} W\n"
                "- Nombre d’alertes : $totalAlerts";
      }

      if (_containsAny(text, [
        "what is the average consumption",
        "what is the maximum consumption",
        "maximum consumption",
        "consommation maximale",
        "maximum consommation",
      ])) {
        final top = _topMeterByConsumption(meters, analytics);

        return english
            ? "The maximum consumption is recorded by meter ${top.key} with ${top.value.toStringAsFixed(2)} kWh."
            : "La consommation maximale est enregistrée par le compteur ${top.key} avec ${top.value.toStringAsFixed(2)} kWh.";
      }

      if (_containsAny(text, [
        "show energy evolution",
        "energy evolution",
        "evolution energetique",
        "évolution énergétique",
        "afficher l evolution",
      ])) {
        final weekly = _totalWeeklyConsumption(meters, analytics);
        final monthly = _totalMonthlyConsumption(meters, analytics);

        return english
            ? "Energy evolution: weekly consumption = ${weekly.toStringAsFixed(2)} kWh, monthly consumption = ${monthly.toStringAsFixed(2)} kWh."
            : "Évolution énergétique : consommation hebdomadaire = ${weekly.toStringAsFixed(2)} kWh, consommation mensuelle = ${monthly.toStringAsFixed(2)} kWh.";
      }

      /// =========================
      /// COSTS
      /// =========================
      if (_containsAny(text, [
        "what is the energy cost today",
        "energy cost today",
        "estimated bill",
        "which meter costs the most",
        "most expensive consumption",
        "cout energetique aujourd hui",
        "coût énergétique aujourd’hui",
        "facture estimee",
        "facture estimée",
        "quel compteur coute le plus cher",
        "consommation la plus couteuse",
      ])) {
        const double pricePerKwh = 0.250;

        final totalConsumption = _totalDailyConsumption(meters, analytics);
        final estimatedCost = totalConsumption * pricePerKwh;

        final top = _topMeterByConsumption(meters, analytics);
        final topCost = top.value * pricePerKwh;

        return english
            ? "The estimated energy cost today is ${estimatedCost.toStringAsFixed(2)} DT.\n"
                "The most expensive meter is ${top.key} with an estimated cost of ${topCost.toStringAsFixed(2)} DT."
            : "Le coût énergétique estimé aujourd’hui est de ${estimatedCost.toStringAsFixed(2)} DT.\n"
                "Le compteur le plus coûteux est ${top.key} avec un coût estimé de ${topCost.toStringAsFixed(2)} DT.";
      }

      /// =========================
      /// ENERGY SAVING
      /// =========================
      if (_containsAny(text, [
        "how can i reduce consumption",
        "give energy saving tips",
        "energy saving tips",
        "how can i save energy",
        "which meters consume too much",
        "comment reduire la consommation",
        "réduire la consommation",
        "conseils d economie",
        "economiser l energie",
        "économiser l énergie",
        "quels compteurs consomment trop",
      ])) {
        final top = _topMeterByConsumption(meters, analytics);

        return english
            ? "Energy-saving tips:\n"
                "- Check meter ${top.key}, because it consumes the most.\n"
                "- Avoid electrical overloads.\n"
                "- Monitor equipment during high-consumption periods.\n"
                "- Follow alerts and analytics regularly."
            : "Conseils d’économie d’énergie :\n"
                "- Vérifier le compteur ${top.key} car il consomme le plus.\n"
                "- Éviter les surcharges électriques.\n"
                "- Contrôler les équipements pendant les périodes de forte consommation.\n"
                "- Suivre régulièrement les alertes et les analyses.";
      }

      /// =========================
      /// HISTORY
      /// =========================
      if (_containsAny(text, [
        "show consumption history",
        "history of meter",
        "consumption history",
        "historique de consommation",
        "afficher l historique",
        "historique du compteur",
      ])) {
        final meterId = _extractMeterId(message);

        if (meterId != null) {
          return english
              ? "You can view the history of meter $meterId in the Meter Details screen."
              : "Vous pouvez consulter l’historique du compteur $meterId dans l’interface Détails du compteur.";
        }

        return english
            ? "Consumption history is available in the Analytics screen or in each Meter Details screen."
            : "L’historique de consommation est disponible dans l’interface Analyses ou dans les détails de chaque compteur.";
      }

      if (_containsAny(text, [
        "show old alerts",
        "old alerts",
        "anciennes alertes",
        "afficher les anciennes alertes",
      ])) {
        return english
            ? "Old alerts can be viewed in the Alerts screen if they are still stored in Firebase."
            : "Les anciennes alertes sont consultables dans l’interface Alertes si elles sont encore enregistrées dans Firebase.";
      }

      /// =========================
      /// SYSTEM
      /// =========================
      if (_containsAny(text, [
        "is the system working normally",
        "are there any system errors",
        "is firebase connected",
        "are the data synchronized",
        "firebase connected",
        "data synchronized",
        "system errors",
        "firebase",
        "systeme fonctionne",
        "système fonctionne",
        "erreurs systeme",
        "firebase est il connecte",
        "donnees synchronisees",
        "données synchronisées",
      ])) {
        return english
            ? "The system is working normally. Realtime Database and Firestore are accessible."
            : "Le système fonctionne normalement. Realtime Database et Firestore sont accessibles.";
      }

      /// =========================
      /// COMPARISON
      /// =========================
      if (_containsAny(text, [
        "compare meters",
        "compare cpt",
        "compare cpt 001 and cpt 002",
        "comparer les compteurs",
        "comparer cpt",
        "comparer cpt 001 et cpt 002",
      ])) {
        final meterIds = _extractAllMeterIds(message);

        if (meterIds.length >= 2) {
          return _compareTwoMeters(
            meters,
            meterIds[0],
            meterIds[1],
            english,
          );
        }

        return english
            ? "Please specify two meters to compare, for example: Compare CPT-001 and CPT-002."
            : "Veuillez préciser deux compteurs à comparer, par exemple : Comparer CPT-001 et CPT-002.";
      }

      if (_containsAny(text, [
        "which meter is the most efficient",
        "which meter is the most stable",
        "most efficient meter",
        "most stable meter",
        "compteur le plus performant",
        "compteur le plus stable",
        "plus performant",
        "plus stable",
      ])) {
        final stableMeters = <String>[];

        meters.forEach((meterId, meterData) {
          final meter = _asMap(meterData);
          final alerts = _meterAlerts(meter);

          if (_isMeterActive(meter) && alerts.isEmpty) {
            stableMeters.add(meterId);
          }
        });

        if (stableMeters.isEmpty) {
          return english
              ? "No perfectly stable meter is currently detected."
              : "Aucun compteur parfaitement stable n’est détecté actuellement.";
        }

        return english
            ? "The most stable meter currently is ${stableMeters.first}."
            : "Le compteur le plus stable actuellement est ${stableMeters.first}.";
      }

      /// =========================
      /// RECOMMENDATIONS / SUMMARY
      /// =========================
      if (_containsAny(text, [
        "what do you recommend",
        "recommend",
        "which meter should be checked",
        "what is the main problem currently",
        "give an energy summary",
        "energy summary",
        "resume",
        "summary",
        "que recommandez vous",
        "recommande",
        "quel compteur doit etre verifie",
        "quel compteur doit être vérifié",
        "principal probleme",
        "principal problème",
        "resume energetique",
        "résumé énergétique",
      ])) {
        final top = _topMeterByConsumption(meters, analytics);
        final totalAlerts = _totalAlerts(meters, workOrders, analytics);
        final totalConsumption = _totalDailyConsumption(meters, analytics);
        final pendingOrders = _pendingWorkOrders(workOrders);

        return english
            ? "Energy summary:\n"
                "- Consumption today: ${totalConsumption.toStringAsFixed(2)} kWh\n"
                "- Alerts: $totalAlerts\n"
                "- Pending work orders: $pendingOrders\n"
                "- Meter to check first: ${top.key}\n"
                "Recommendation: monitor meter ${top.key} and process open work orders."
            : "Résumé énergétique :\n"
                "- Consommation aujourd’hui : ${totalConsumption.toStringAsFixed(2)} kWh\n"
                "- Nombre d’alertes : $totalAlerts\n"
                "- Work orders en attente : $pendingOrders\n"
                "- Compteur à vérifier en priorité : ${top.key}\n"
                "Recommandation : surveiller le compteur ${top.key} et traiter les work orders ouverts.";
      }

      /// =========================
      /// DEFAULT
      /// =========================
      return english
          ? "I did not understand your question. Try asking about alerts, meters, consumption, statistics, predictions or work orders."
          : "Je n’ai pas compris votre question. Essayez de demander des informations sur les alertes, les compteurs, la consommation, les statistiques, les prédictions ou les work orders.";
    } catch (e) {
      return english
          ? "An error occurred while analyzing Firebase data: $e"
          : "Une erreur est survenue lors de l’analyse des données Firebase : $e";
    }
  }

  /// ============================================================
  /// FIREBASE READERS
  /// ============================================================

  Future<Map<String, dynamic>> _getAnalyticsFromFirestore() async {
    final snapshot = await firestore.collection("analytics").doc("global").get();
    return snapshot.data() ?? {};
  }

  Future<List<Map<String, dynamic>>> _getAnalyticsDocsFromFirestore() async {
    final snapshot = await firestore.collection("analytics").get();

    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data["id"] = doc.id;
      return data;
    }).toList();
  }

  Future<List<Map<String, dynamic>>> _getWorkOrdersFromFirestore() async {
    final snapshot = await firestore.collection("work_orders").get();

    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data["id"] = doc.id;
      return data;
    }).toList();
  }

  Future<Map<String, dynamic>> _getMetersFromFirestore() async {
    final snapshot = await firestore.collection("meters").get();

    final result = <String, dynamic>{};

    for (final doc in snapshot.docs) {
      result[doc.id] = Map<String, dynamic>.from(doc.data());
    }

    return result;
  }

  Future<Map<String, dynamic>> _getMetersFromRealtimeDatabase() async {
    final snapshot = await realtimeDb.child("meters").get();

    if (!snapshot.exists || snapshot.value == null) {
      return {};
    }

    return _asMap(snapshot.value);
  }

  /// ============================================================
  /// ALERTS + WORK ORDERS
  /// ============================================================

  int _totalAlerts(
    Map<String, dynamic> meters,
    List<Map<String, dynamic>> workOrders,
    Map<String, dynamic> analytics,
  ) {
    int total = 0;

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final alerts = _meterAlerts(meter);
      total += alerts.length;
    });

    total += workOrders.length;

    if (total > 0) return total;

    return _toInt(analytics["total_alerts"]);
  }

  List<String> _criticalAlertMeters(
    Map<String, dynamic> meters,
    List<Map<String, dynamic>> workOrders,
  ) {
    final result = <String>{};

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final alerts = _meterAlerts(meter);

      alerts.forEach((alertId, alertData) {
        final alert = _asMap(alertData);
        final severity = _normalize(alert["severity"].toString());
        final priority = _normalize(alert["priority"].toString());

        if (severity == "critical" ||
            severity == "critique" ||
            priority == "critical" ||
            priority == "high") {
          result.add(meterId);
        }
      });
    });

    for (final order in workOrders) {
      final priority = _normalize(order["priority"].toString());
      final alertType = _normalize(order["alertType"].toString());
      final meterId = order["meterId"]?.toString();

      if (meterId != null &&
          meterId.isNotEmpty &&
          (priority == "critical" ||
              priority == "high" ||
              alertType.contains("critical"))) {
        result.add(meterId);
      }
    }

    return result.toList();
  }

  Map<String, int> _alertsStatus(
    Map<String, dynamic> meters,
    List<Map<String, dynamic>> workOrders,
  ) {
    int open = 0;
    int resolved = 0;

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final alerts = _meterAlerts(meter);

      alerts.forEach((alertId, alertData) {
        final alert = _asMap(alertData);
        final status = _normalize(alert["status"].toString());

        if (_isCompletedStatus(status)) {
          resolved++;
        } else {
          open++;
        }
      });
    });

    for (final order in workOrders) {
      final status = _normalize(order["status"].toString());

      if (_isCompletedStatus(status)) {
        resolved++;
      } else {
        open++;
      }
    }

    return {
      "open": open,
      "resolved": resolved,
    };
  }

  MapEntry<String, int> _topMeterByAlerts(
    Map<String, dynamic> meters,
    List<Map<String, dynamic>> workOrders,
  ) {
    final counts = <String, int>{};

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final alerts = _meterAlerts(meter);
      counts[meterId] = (counts[meterId] ?? 0) + alerts.length;
    });

    for (final order in workOrders) {
      final meterId = order["meterId"]?.toString();

      if (meterId != null && meterId.isNotEmpty) {
        counts[meterId] = (counts[meterId] ?? 0) + 1;
      }
    }

    if (counts.isEmpty) {
      return const MapEntry("N/A", 0);
    }

    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.first;
  }

  int _pendingWorkOrders(List<Map<String, dynamic>> workOrders) {
    int pending = 0;

    for (final order in workOrders) {
      final status = _normalize(order["status"].toString());

      if (!_isCompletedStatus(status)) {
        pending++;
      }
    }

    return pending;
  }

  /// ============================================================
  /// CONSUMPTION + POWER
  /// ============================================================

  double _totalDailyConsumption(
    Map<String, dynamic> meters,
    Map<String, dynamic> analytics,
  ) {
    double total = 0;

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      total += _meterDailyEnergy(meter);
    });

    if (total > 0) return total;

    return _toDouble(analytics["total_daily_consumption"]);
  }

  double _totalWeeklyConsumption(
    Map<String, dynamic> meters,
    Map<String, dynamic> analytics,
  ) {
    final firestoreValue = _toDouble(analytics["total_weekly_consumption"]);

    if (firestoreValue > 0) return firestoreValue;

    double total = 0;

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final daily = _asMap(meter["daily"]);

      if (daily.isNotEmpty) {
        total += _sumMapValues(daily);
      } else {
        total += _meterDailyEnergy(meter) * 7;
      }
    });

    return total;
  }

  double _totalMonthlyConsumption(
    Map<String, dynamic> meters,
    Map<String, dynamic> analytics,
  ) {
    final firestoreValue = _toDouble(analytics["total_monthly_consumption"]);

    if (firestoreValue > 0) return firestoreValue;

    double total = 0;

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final monthly = _asMap(meter["monthly"]);
      final statistics = _asMap(meter["statistics"]);

      if (monthly.isNotEmpty) {
        total += _sumMapValues(monthly);
      } else if (statistics.containsKey("monthly_consumption")) {
        total += _toDouble(statistics["monthly_consumption"]);
      } else {
        total += _meterDailyEnergy(meter) * 30;
      }
    });

    return total;
  }

  double _analyticsMonthlyConsumption(
    List<Map<String, dynamic>> analyticsDocs,
  ) {
    double total = 0;

    for (final doc in analyticsDocs) {
      total += _toDouble(doc["consumption"]);
      total += _toDouble(doc["total_consumption"]);
      total += _toDouble(doc["total_monthly_consumption"]);
    }

    return total;
  }

  double _predictedConsumption(
    Map<String, dynamic> meters,
    Map<String, dynamic> analytics,
  ) {
    final firestoreValue = _toDouble(analytics["predicted_consumption"]);

    if (firestoreValue > 0) return firestoreValue;

    final today = _totalDailyConsumption(meters, analytics);

    return today * 1.05;
  }

  double _averageConsumption(Map<String, dynamic> meters) {
    if (meters.isEmpty) return 0;

    double total = 0;

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      total += _meterDailyEnergy(meter);
    });

    return total / meters.length;
  }

  double _totalPower(
    Map<String, dynamic> meters,
    Map<String, dynamic> analytics,
  ) {
    final firestoreValue = _toDouble(analytics["total_power"]);

    if (firestoreValue > 0) return firestoreValue;

    double total = 0;

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final latest = _meterLatest(meter);
      total += _toDouble(latest["power"]);
    });

    return total;
  }

  double _averagePower(
    Map<String, dynamic> meters,
    Map<String, dynamic> analytics,
  ) {
    final firestoreValue = _toDouble(analytics["average_power"]);

    if (firestoreValue > 0) return firestoreValue;

    if (meters.isEmpty) return 0;

    return _totalPower(meters, analytics) / meters.length;
  }

  MapEntry<String, double> _topMeterByConsumption(
    Map<String, dynamic> meters,
    Map<String, dynamic> analytics,
  ) {
    String topMeter = analytics["top_meter_id"]?.toString() ?? "N/A";
    double maxConsumption = _toDouble(analytics["top_meter_energy_today"]);

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final energy = _meterDailyEnergy(meter);

      if (energy > maxConsumption) {
        maxConsumption = energy;
        topMeter = meterId;
      }
    });

    return MapEntry(topMeter, maxConsumption);
  }

  MapEntry<String, double> _minMeterByConsumption(
    Map<String, dynamic> meters,
  ) {
    String minMeter = "N/A";
    double minConsumption = double.infinity;

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final energy = _meterDailyEnergy(meter);

      if (energy < minConsumption) {
        minConsumption = energy;
        minMeter = meterId;
      }
    });

    if (minConsumption == double.infinity) {
      return const MapEntry("N/A", 0.0);
    }

    return MapEntry(minMeter, minConsumption);
  }

  MapEntry<String, double> _topMeterByPower(Map<String, dynamic> meters) {
    String topMeter = "N/A";
    double maxPower = 0;

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final latest = _meterLatest(meter);
      final power = _toDouble(latest["power"]);

      if (power > maxPower) {
        maxPower = power;
        topMeter = meterId;
      }
    });

    return MapEntry(topMeter, maxPower);
  }

  /// ============================================================
  /// REGIONS
  /// ============================================================

  Map<String, double> _calculateRegionConsumption(
    Map<String, dynamic> meters,
  ) {
    final regions = <String, double>{};

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final info = _asMap(meter["info"]);
      final latest = _meterLatest(meter);
      final monthly = _asMap(meter["monthly"]);
      final statistics = _asMap(meter["statistics"]);

      final region = info["region"]?.toString() ??
          meter["region"]?.toString() ??
          "Unknown";

      double consumption = 0;

      if (monthly.isNotEmpty) {
        consumption = _sumMapValues(monthly);
      } else {
        consumption = _toDouble(
          statistics["monthly_consumption"] ??
              statistics["daily_consumption"] ??
              latest["energy_today"] ??
              latest["energy"] ??
              latest["consumption"],
        );
      }

      regions[region] = (regions[region] ?? 0) + consumption;
    });

    return regions;
  }

  double _regionValue(Map<String, double> regions, String regionName) {
    for (final entry in regions.entries) {
      if (_normalize(entry.key) == _normalize(regionName)) {
        return entry.value;
      }
    }

    return 0;
  }

  List<String> _metersByRegion(
    Map<String, dynamic> meters,
    String regionName,
  ) {
    final result = <String>[];

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final info = _asMap(meter["info"]);

      final region = info["region"]?.toString() ??
          meter["region"]?.toString() ??
          "";

      if (_normalize(region) == _normalize(regionName)) {
        result.add(meterId);
      }
    });

    return result;
  }

  /// ============================================================
  /// METER HELPERS
  /// ============================================================

  Map<String, dynamic> _meterLatest(Map<String, dynamic> meter) {
    return _asMap(meter["latest"]);
  }

  Map<String, dynamic> _meterAlerts(Map<String, dynamic> meter) {
    return _asMap(meter["alerts"]);
  }

  String _meterStatus(Map<String, dynamic> meter) {
    final info = _asMap(meter["info"]);

    return _normalize(
      info["status"]?.toString() ??
          meter["status"]?.toString() ??
          "",
    );
  }

  double _meterDailyEnergy(Map<String, dynamic> meter) {
    final latest = _meterLatest(meter);
    final statistics = _asMap(meter["statistics"]);
    final daily = _asMap(meter["daily"]);

    final directValue = _toDouble(
      latest["energy_today"] ??
          latest["daily_consumption"] ??
          latest["consumption"] ??
          latest["energy"] ??
          statistics["daily_consumption"] ??
          statistics["energy_today"] ??
          meter["energy_today"],
    );

    if (directValue > 0) return directValue;

    if (daily.isNotEmpty) {
      return _sumMapValues(daily) / daily.length;
    }

    return 0;
  }

  bool _isMeterActive(Map<String, dynamic> meter) {
    final status = _meterStatus(meter);
    final latest = _meterLatest(meter);

    if (_isActiveStatus(status)) return true;
    if (_isInactiveStatus(status)) return false;

    return latest.isNotEmpty;
  }

  List<String> _activeMeterIds(Map<String, dynamic> meters) {
    final result = <String>[];

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);

      if (_isMeterActive(meter)) {
        result.add(meterId);
      }
    });

    return result;
  }

  List<String> _inactiveMeterIds(Map<String, dynamic> meters) {
    final result = <String>[];

    meters.forEach((meterId, meterData) {
      final meter = _asMap(meterData);
      final status = _meterStatus(meter);
      final latest = _meterLatest(meter);

      if (_isInactiveStatus(status) || latest.isEmpty) {
        result.add(meterId);
      }
    });

    return result;
  }

  bool _isActiveStatus(String status) {
    final value = _normalize(status);

    return value == "online" ||
        value == "active" ||
        value == "actif" ||
        value == "connecte" ||
        value == "connected";
  }

  bool _isInactiveStatus(String status) {
    final value = _normalize(status);

    return value == "offline" ||
        value == "inactive" ||
        value == "inactif" ||
        value == "hors ligne" ||
        value == "deconnecte" ||
        value == "disconnected";
  }

  bool _isCompletedStatus(String status) {
    final value = _normalize(status);

    return value == "completed" ||
        value == "done" ||
        value == "closed" ||
        value == "resolved" ||
        value == "termine" ||
        value == "terminee" ||
        value == "resolue" ||
        value == "résolue";
  }

  /// ============================================================
  /// COMPARISON
  /// ============================================================

  String _compareTwoMeters(
    Map<String, dynamic> meters,
    String meterId1,
    String meterId2,
    bool english,
  ) {
    if (!meters.containsKey(meterId1) || !meters.containsKey(meterId2)) {
      return english
          ? "One of the two meters does not exist in the system."
          : "Un des deux compteurs n’existe pas dans le système.";
    }

    final meter1 = _asMap(meters[meterId1]);
    final meter2 = _asMap(meters[meterId2]);

    final latest1 = _meterLatest(meter1);
    final latest2 = _meterLatest(meter2);

    final energy1 = _meterDailyEnergy(meter1);
    final energy2 = _meterDailyEnergy(meter2);

    final power1 = _toDouble(latest1["power"]);
    final power2 = _toDouble(latest2["power"]);

    return english
        ? "Comparison between $meterId1 and $meterId2:\n"
            "- $meterId1: ${energy1.toStringAsFixed(2)} kWh, ${power1.toStringAsFixed(2)} W\n"
            "- $meterId2: ${energy2.toStringAsFixed(2)} kWh, ${power2.toStringAsFixed(2)} W"
        : "Comparaison entre $meterId1 et $meterId2 :\n"
            "- $meterId1 : ${energy1.toStringAsFixed(2)} kWh, ${power1.toStringAsFixed(2)} W\n"
            "- $meterId2 : ${energy2.toStringAsFixed(2)} kWh, ${power2.toStringAsFixed(2)} W";
  }

  /// ============================================================
  /// GLOBAL HELPERS
  /// ============================================================

  bool _containsAny(String text, List<String> words) {
    for (final word in words) {
      if (text.contains(_normalize(word))) {
        return true;
      }
    }

    return false;
  }

  bool _isEnglish(String text) {
    return _containsAny(text, [
      "hi",
      "hello",
      "hey",
      "how",
      "what",
      "which",
      "show",
      "compare",
      "consumption",
      "meter",
      "meters",
      "alerts",
      "alert",
      "energy",
      "system",
      "work orders",
      "maintenance",
      "predict",
      "forecast",
      "thank",
      "thanks",
      "total",
      "active",
      "offline",
      "summary",
      "resume",
      "cost",
      "bill",
      "power",
      "overload",
      "overvoltage",
      "statistics",
    ]);
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll("é", "e")
        .replaceAll("è", "e")
        .replaceAll("ê", "e")
        .replaceAll("ë", "e")
        .replaceAll("à", "a")
        .replaceAll("â", "a")
        .replaceAll("ä", "a")
        .replaceAll("î", "i")
        .replaceAll("ï", "i")
        .replaceAll("ô", "o")
        .replaceAll("ö", "o")
        .replaceAll("ù", "u")
        .replaceAll("û", "u")
        .replaceAll("ü", "u")
        .replaceAll("ç", "c")
        .replaceAll("’", " ")
        .replaceAll("'", " ")
        .replaceAll("-", " ")
        .replaceAll("?", "")
        .replaceAll(",", "")
        .replaceAll(".", "")
        .replaceAll(RegExp(r"\s+"), " ")
        .trim();
  }

  int _toInt(dynamic value) {
    if (value == null) return 0;

    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();

    final regex = RegExp(r"[-+]?\d+");
    final match = regex.firstMatch(value.toString());

    if (match == null) return 0;

    return int.tryParse(match.group(0)!) ?? 0;
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0;

    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();

    final textValue = value.toString().replaceAll(",", ".");
    final regex = RegExp(r"[-+]?\d*\.?\d+");
    final match = regex.firstMatch(textValue);

    if (match == null) return 0;

    return double.tryParse(match.group(0)!) ?? 0;
  }

  double _sumMapValues(Map<String, dynamic> map) {
    double total = 0;

    map.forEach((key, value) {
      total += _toDouble(value);
    });

    return total;
  }

  Map<String, dynamic> _asMap(dynamic value) {
    final converted = _convertFirebaseValue(value);

    if (converted is Map<String, dynamic>) {
      return converted;
    }

    if (converted is Map) {
      return Map<String, dynamic>.from(converted);
    }

    return {};
  }

  dynamic _convertFirebaseValue(dynamic value) {
    if (value is Map) {
      final result = <String, dynamic>{};

      value.forEach((key, val) {
        result[key.toString()] = _convertFirebaseValue(val);
      });

      return result;
    }

    if (value is List) {
      final result = <String, dynamic>{};

      for (int i = 0; i < value.length; i++) {
        result[i.toString()] = _convertFirebaseValue(value[i]);
      }

      return result;
    }

    return value;
  }

  String? _extractMeterId(String message) {
    final regex = RegExp(
      r"(CPT)[-\s]?(\d+)",
      caseSensitive: false,
    );

    final match = regex.firstMatch(message);

    if (match == null) return null;

    final number = match.group(2)!.padLeft(3, "0");

    return "CPT-$number";
  }

  List<String> _extractAllMeterIds(String message) {
    final regex = RegExp(
      r"(CPT)[-\s]?(\d+)",
      caseSensitive: false,
    );

    return regex.allMatches(message).map((match) {
      final number = match.group(2)!.padLeft(3, "0");
      return "CPT-$number";
    }).toList();
  }
}